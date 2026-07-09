REPORT zgp9_version_generate.

START-OF-SELECTION.

  DATA lv_scan_job_id TYPE zgp9_scan_job-scan_job_id.
  DATA lv_started_at   TYPE zgp9_scan_job-started_at.
  DATA lt_logs         TYPE ztlogtask.
  " STEP 1: generate a unique execution id for this run
  TRY.
      lv_scan_job_id = cl_system_uuid=>create_uuid_x16_static( ).
    CATCH cx_uuid_error.
      CLEAR lt_logs.
      APPEND VALUE #(
        object_id      = sy-uname
        object_id_type = zcl_log_registry=>gc_scanjob_type
        action_type    = zcl_log_registry=>gc_action_run_scan
        log_result     = zcl_log_registry=>gc_result_fail
        remarks        = |Scan Job automatic trigger fail: could not generate execution id|
      ) TO lt_logs.
      zcl_log_registry=>clear_log_tasks( ).
      zcl_log_registry=>write_log_fail( lt_logs ).

      MESSAGE 'Could not generate execution id for scan job' TYPE 'E'.
  ENDTRY.

  GET TIME STAMP FIELD lv_started_at.

  " STEP 2: create the header directly — this report has no RAP/UI
  " transaction to go through (it's a background job), so a plain
  " Open SQL INSERT plays the same role lhc_ScanJob~runScan's CREATE
  " does for the user-triggered path. Status starts at 'R' (running);
  " everything else is filled in later by finalize_scan_job.
  INSERT zgp9_scan_job FROM @( VALUE #(
    scan_job_id = lv_scan_job_id
    status       = 'R'
    trigger_type = 'A'
    started_at   = lv_started_at
    triggered_by = sy-uname
  ) ).

  IF sy-subrc <> 0.
    CLEAR lt_logs.
    APPEND VALUE #(
      object_id      = lv_scan_job_id
      object_id_type = zcl_log_registry=>gc_scanjob_type
      action_type    = zcl_log_registry=>gc_action_run_scan
      log_result     = zcl_log_registry=>gc_result_fail
      remarks        = |Scan Job { lv_scan_job_id } automatic trigger fail: could not create scan job header|
    ) TO lt_logs.
    zcl_log_registry=>clear_log_tasks( ).
    zcl_log_registry=>write_log_fail( lt_logs ).

    MESSAGE 'Could not create scan job header' TYPE 'E'.
  ENDIF.

  COMMIT WORK AND WAIT.

  " STEP 3: run the scan bound to this execution id. The service closes
  " the same header row itself via finalize_scan_job once it's done —
  " success or error — so nothing further is needed here.
  NEW zcl_version_scan_service( iv_scan_job_id = lv_scan_job_id )->runscan( ).
*CONSTANTS: lc_group_type_v2 TYPE zgp9_registry-group_type VALUE '001',
*           lc_group_type_v4 TYPE zgp9_registry-group_type VALUE '002',
*           lc_status_p      TYPE zgp9_grp_stat_de VALUE 'P',
*           lc_status_u      TYPE zgp9_grp_stat_de VALUE 'U'.
*
*TYPES: BEGIN OF ty_registry,
*         GroupId   TYPE zgp9_grp_id_de,
*         GroupName TYPE zgp9_grp_name_de,
*         GroupType TYPE zgp9_grp_type_de,
*         VersionNo TYPE zgp9_registry-version_no,
*         Status    TYPE zgp9_grp_stat_de,
*       END OF ty_registry.
*
*DATA: gt_registry        TYPE SORTED TABLE OF ty_registry WITH UNIQUE KEY GroupId,
*      gt_unpublished     TYPE SORTED TABLE OF ty_registry WITH UNIQUE KEY GroupId,
*      gt_generateVersion TYPE SORTED TABLE OF ty_registry WITH UNIQUE KEY GroupId,
*      lt_v2_keys         TYPE zcl_registry_helper=>tt_v2_keys,
*      lt_v4_keys         TYPE zcl_registry_helper=>tt_v4_keys,
*      gt_logs            TYPE ztlogtask.
*
*SELECT group_id   AS GroupId,
*       group_name AS GroupName,
*       group_type AS GroupType,
*       version_no AS VersionNo,
*       status
*  FROM zgp9_registry
*  WHERE status = @lc_status_p
*  INTO CORRESPONDING FIELDS OF TABLE @gt_registry.
*
*" Build both key tables in one pass
*LOOP AT gt_registry INTO DATA(ls_registry).
*  CASE ls_registry-GroupType.
*    WHEN lc_group_type_v2.
*      APPEND VALUE #(
*        object_name     = ls_registry-GroupName
*        service_version = ls_registry-VersionNo
*      ) TO lt_v2_keys.
*    WHEN lc_group_type_v4.
*      APPEND VALUE #(
*        group_name = ls_registry-GroupName
*      ) TO lt_v4_keys.
*  ENDCASE.
*ENDLOOP.
*
*DATA(lt_v2_hits) = zcl_registry_helper=>fetch_existing_v2( lt_v2_keys ).
*DATA(lt_v4_hits) = zcl_registry_helper=>fetch_existing_v4( lt_v4_keys ).
*
*" Classify into unpublished vs needs generation
*LOOP AT gt_registry ASSIGNING FIELD-SYMBOL(<ls_registry>).
*  CASE <ls_registry>-GroupType.
*    WHEN lc_group_type_v2.
*      IF zcl_registry_helper=>is_v2_found(
*             iv_service_name = <ls_registry>-GroupName
*             iv_version_no   = <ls_registry>-VersionNo
*             it_hits         = lt_v2_hits ) = abap_true.
*        INSERT <ls_registry> INTO TABLE gt_generateVersion.
*      ELSE.
*        INSERT <ls_registry> INTO TABLE gt_unpublished.
*      ENDIF.
*    WHEN lc_group_type_v4.
*      IF zcl_registry_helper=>is_v4_found(
*            iv_service_name = <ls_registry>-GroupName
*            it_hits         = lt_v4_hits ) = abap_true.
*        INSERT <ls_registry> INTO TABLE gt_generateVersion.
*      ELSE.
*        INSERT <ls_registry> INTO TABLE gt_unpublished.
*      ENDIF.
*    WHEN OTHERS.
*  ENDCASE.
*ENDLOOP.
*
**&---------------------------------------------------------------------*
**&  PHASE 1 — Unpublish: one batch MODIFY, one batch COMMIT.
**&  Disjoint from phase 2's key set, so a partial failure here has no
**&  bearing on phase 2's correctness — any entry that fails to update
**&  simply stays at status 'P' and is naturally retried next run.
**&---------------------------------------------------------------------*
*IF gt_unpublished IS NOT INITIAL.
*
*  MODIFY ENTITIES OF zi_registry PRIVILEGED
*    ENTITY registry
*    UPDATE FIELDS ( status )
*    WITH VALUE #(
*        FOR gs_registry IN gt_unpublished
*        ( %key-GroupId = gs_registry-GroupId
*          %data-status = lc_status_u ) )
*    FAILED FINAL(it_failed)
*    MAPPED FINAL(it_mapped)
*    REPORTED FINAL(it_reported).
*
*  COMMIT ENTITIES
*      RESPONSE OF zi_registry
*      FAILED   DATA(lt_commit_failed)
*      REPORTED DATA(lt_commit_reported).
*
*  " ── Log fails: any key in FAILED (MODIFY-level) never made it to
*  " ── the DB at all — log immediately. ──
*  CLEAR gt_logs.
*  LOOP AT it_failed-registry INTO DATA(ls_unpub_failed).
*    DATA(ls_unpub_src) = VALUE ty_registry(
*      GroupId = ls_unpub_failed-GroupId
*      GroupName = COND #( WHEN line_exists( gt_unpublished[ GroupId = ls_unpub_failed-GroupId ] )
*                           THEN gt_unpublished[ GroupId = ls_unpub_failed-GroupId ]-GroupName
*                           ELSE space ) ).
*    APPEND VALUE #(
*      object_id      = ls_unpub_failed-GroupId
*      object_id_type = zcl_log_registry=>gc_registry_type
*      action_type    = zcl_log_registry=>gc_action_unpublish
*      log_result     = zcl_log_registry=>gc_result_fail
*      remarks        = |Unpublish for { ls_unpub_src-GroupName } fail: MODIFY rejected the status update|
*    ) TO gt_logs.
*  ENDLOOP.
*
*  " ── Everything in gt_unpublished that did NOT fail at MODIFY level is
*  " ── a candidate success — UPDATE never populates MAPPED, so absence
*  " ── from FAILED is the only signal we get for "this key went through". ──
*  DATA(lt_unpub_ok) = gt_unpublished.
*  LOOP AT it_failed-registry INTO DATA(ls_unpub_failed2).
*    DELETE lt_unpub_ok WHERE GroupId = ls_unpub_failed2-GroupId.
*  ENDLOOP.
*
*  IF lt_commit_failed IS NOT INITIAL.
*    " commit_failed applies to the whole batch — every key that survived
*    " the MODIFY still has an uncertain DB write status, so log all of
*    " them as failed rather than assuming partial success.
*    LOOP AT lt_unpub_ok INTO DATA(ls_unpub_uncertain).
*      APPEND VALUE #(
*        object_id      = ls_unpub_uncertain-GroupId
*        object_id_type = zcl_log_registry=>gc_registry_type
*        action_type    = zcl_log_registry=>gc_action_unpublish
*        log_result     = zcl_log_registry=>gc_result_fail
*        remarks        = |Unpublish for { ls_unpub_uncertain-GroupName } fail: COMMIT ENTITIES failed|
*      ) TO gt_logs.
*    ENDLOOP.
*
*  ELSE.
*    LOOP AT lt_unpub_ok INTO DATA(ls_unpub_success).
*      APPEND VALUE #(
*        object_id      = ls_unpub_success-GroupId
*        object_id_type = zcl_log_registry=>gc_registry_type
*        action_type    = zcl_log_registry=>gc_action_unpublish
*        log_result     = zcl_log_registry=>gc_result_success
*        remarks        = |Unpublish for { ls_unpub_success-GroupName } successfully: service not found on gateway, status set to 'U'|
*      ) TO gt_logs.
*    ENDLOOP.
*  ENDIF.
*
*
*  DATA(lt_unpub_fail_only) = VALUE ztlogtask(
*    FOR ls_log IN gt_logs
*    WHERE ( log_result = zcl_log_registry=>gc_result_fail )
*    ( ls_log )
*  ).
*  IF lt_unpub_fail_only IS NOT INITIAL.
*    zcl_log_registry=>clear_log_tasks( ).
*    zcl_log_registry=>write_log_fail( lt_unpub_fail_only ).
*  ENDIF.
*
*  DATA(lt_unpub_success_only) = VALUE ztlogtask(
*    FOR ls_log IN gt_logs
*    WHERE ( log_result = zcl_log_registry=>gc_result_success )
*    ( ls_log )
*  ).
*  IF lt_unpub_success_only IS NOT INITIAL.
*    zcl_log_registry=>register_log( lt_unpub_success_only ).
*    zcl_log_registry=>write_log_success( ).
*  ENDIF.
*
*ENDIF.
*
*
**&---------------------------------------------------------------------*
**&  PHASE 2 — Generate version: one key per transaction.
**&  Each iteration is fully isolated: its own EML call, its own
**&  COMMIT/ROLLBACK ENTITIES, its own log write — so one key's failure
**&  never affects another key's already-committed result.
**&---------------------------------------------------------------------*
*LOOP AT gt_generateVersion INTO DATA(ls_gen).
*
*  DATA lt_keys TYPE zcl_version_generator=>tt_registry_keys.
*  CLEAR lt_keys.
*  APPEND VALUE #( GroupId = ls_gen-GroupId ) TO lt_keys.
*
*  DATA(lo_generator) = NEW zcl_version_generator( ).
*
*  TRY.
*      DATA(ls_gen_result) = lo_generator->generate( it_keys = lt_keys ).
*
*      IF ls_gen_result-failed-registry IS NOT INITIAL.
*        ROLLBACK ENTITIES.
*
*        CLEAR gt_logs.
*        APPEND VALUE #(
*          object_id    = ls_gen-GroupId
*        object_id_type  = zcl_log_registry=>gc_registry_type
*          action_type = zcl_log_registry=>gc_action_create_version
*          log_result  = zcl_log_registry=>gc_result_fail
*          remarks     = |Generate Version for { ls_gen-GroupName } fail: persist reported a failed entity|
*        ) TO gt_logs.
*        zcl_log_registry=>clear_log_tasks( ).
*        zcl_log_registry=>write_log_fail( gt_logs ).
*
*        CONTINUE.
*      ENDIF.
*
*      COMMIT ENTITIES
*        RESPONSE OF zi_registry
*        FAILED   DATA(lt_gen_commit_failed)
*        REPORTED DATA(lt_gen_commit_reported).
*
*      IF lt_gen_commit_failed IS NOT INITIAL.
*        CLEAR gt_logs.
*        APPEND VALUE #(
*          object_id    = ls_gen-GroupId
*          object_id_type  = zcl_log_registry=>gc_registry_type
*          action_type = zcl_log_registry=>gc_action_create_version
*          log_result  = zcl_log_registry=>gc_result_fail
*          remarks     = |Generate Version for { ls_gen-GroupName } fail: COMMIT ENTITIES failed|
*        ) TO gt_logs.
*        zcl_log_registry=>clear_log_tasks( ).
*        zcl_log_registry=>write_log_fail( gt_logs ).
*
*        CONTINUE.
*      ENDIF.
*
*      CLEAR gt_logs.
*      LOOP AT ls_gen_result-mapped-version INTO DATA(ls_new_version).
*        APPEND VALUE #(
*          object_id  = ls_new_version-VersionId
*          object_id_type  = zcl_log_registry=>gc_version_type
*          action_type = zcl_log_registry=>gc_action_create_version
*          log_result  = zcl_log_registry=>gc_result_success
*          remarks     = |Generate Version for { ls_gen-GroupName } successfully!|
*        ) TO gt_logs.
*      ENDLOOP.
*
*      IF gt_logs IS INITIAL.
*
*        APPEND VALUE #(
*          object_id    = ls_gen-GroupId
*          object_id_type  = zcl_log_registry=>gc_registry_type
*          action_type = zcl_log_registry=>gc_action_create_version
*          log_result  = zcl_log_registry=>gc_result_success
*          remarks     = |Generate Version for { ls_gen-GroupName } successfully!|
*        ) TO gt_logs.
*      ENDIF.
*    LOOP AT ls_gen_result-mapped-detail INTO DATA(ls_new_detail_rpt).
*
*      APPEND VALUE #(
*        object_id   = ls_new_detail_rpt-DetailId
*        object_id_type  = zcl_log_registry=>gc_detail_type
*        action_type = zcl_log_registry=>gc_action_create_version
*        log_result  = zcl_log_registry=>gc_result_success
*        remarks     = |Generate Detail{ ls_new_detail_rpt-DetailId } successfully!|
*      ) TO gt_logs.
*
*    ENDLOOP.
*      zcl_log_registry=>register_log( gt_logs ).
*      IF zcl_log_registry=>has_log_tasks( ).
*        zcl_log_registry=>write_log_success( ).
*      ENDIF.
*
*    CATCH zcx_gsu26gp9 INTO DATA(lo_application_ex).
*      ROLLBACK ENTITIES.
*
*      CLEAR gt_logs.
*      zcl_log_registry=>clear_log_tasks( ).
*      APPEND VALUE #(
*        object_id    = ls_gen-GroupId
*        object_id_type  = zcl_log_registry=>gc_registry_type
*        action_type = zcl_log_registry=>gc_action_create_version
*        log_result  = zcl_log_registry=>gc_result_fail
*        remarks     = |Generate Version for { ls_gen-GroupName } fail: { lo_application_ex->mv_detail }|
*      ) TO gt_logs.
*      zcl_log_registry=>write_log_fail( gt_logs ).
*
*  ENDTRY.
*
*ENDLOOP.
