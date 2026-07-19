CLASS zcl_version_scan_service DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      gc_group_type_v2 TYPE zgp9_registry-group_type VALUE '001',
      gc_group_type_v4 TYPE zgp9_registry-group_type VALUE '002',
      gc_status_p      TYPE zgp9_grp_stat_de VALUE 'P',
      gc_status_u      TYPE zgp9_grp_stat_de VALUE 'U'.

    CONSTANTS:
      gc_job_status_running   TYPE zgp9_scan_job-status VALUE 'R',
      gc_job_status_completed TYPE zgp9_scan_job-status VALUE 'C',
      gc_job_status_error     TYPE zgp9_scan_job-status VALUE 'F'.

    TYPES:
      BEGIN OF ty_registry,
        GroupId   TYPE zgp9_grp_id_de,
        GroupName TYPE zgp9_grp_name_de,
        GroupType TYPE zgp9_grp_type_de,
        VersionNo TYPE zgp9_registry-version_no,
        Status    TYPE zgp9_grp_stat_de,
      END OF ty_registry,
      tt_registry TYPE SORTED TABLE OF ty_registry WITH UNIQUE KEY GroupId.

    METHODS constructor
      IMPORTING iv_scan_job_id TYPE zgp9_scan_job-scan_job_id.

    METHODS runscan.

  PRIVATE SECTION.

    DATA:
      gv_scan_job_id     TYPE zgp9_scan_job-scan_job_id,
      gv_change_count     TYPE i,   " registry status changes (P -> U)
      gv_new_version_count TYPE i,  " versions actually persisted
      gt_registry         TYPE tt_registry,
      gt_unpublished       TYPE tt_registry,
      gt_generateVersion   TYPE tt_registry,
      gt_logs              TYPE ztlogtask.

    METHODS select_registry
      RETURNING VALUE(rt_registry) TYPE tt_registry.

    METHODS classify_registry
      IMPORTING it_registry         TYPE tt_registry
      EXPORTING et_unpublished      TYPE tt_registry
                et_generate_version TYPE tt_registry.

    METHODS process_unpublish
      IMPORTING it_unpublished TYPE tt_registry.

    METHODS process_generate_version
      IMPORTING it_generate_version TYPE tt_registry.

    METHODS finalize_scan_job
      IMPORTING iv_status TYPE zgp9_scan_job-status.

ENDCLASS.


CLASS zcl_version_scan_service IMPLEMENTATION.

  METHOD constructor.
    gv_scan_job_id = iv_scan_job_id.
  ENDMETHOD.


  METHOD runscan.

    TRY.
        gt_registry = select_registry( ).

        classify_registry(
          EXPORTING it_registry         = gt_registry
          IMPORTING et_unpublished      = gt_unpublished
                    et_generate_version = gt_generateVersion ).

        IF gt_unpublished IS NOT INITIAL.
          process_unpublish( gt_unpublished ).
        ENDIF.

        IF gt_generateVersion IS NOT INITIAL.
          process_generate_version( gt_generateVersion ).
        ENDIF.

        finalize_scan_job( gc_job_status_completed ).

      CATCH cx_root INTO DATA(lo_unexpected_ex).
        finalize_scan_job( gc_job_status_error ).

    ENDTRY.

  ENDMETHOD.


  METHOD select_registry.
    SELECT group_id   AS GroupId,
           group_name AS GroupName,
           group_type AS GroupType,
           version_no AS VersionNo,
           status
      FROM zgp9_registry
      WHERE status = @gc_status_p
      INTO CORRESPONDING FIELDS OF TABLE @rt_registry.
  ENDMETHOD.


  METHOD classify_registry.
   DATA lt_v2_keys TYPE zcl_registry_helper=>tt_v2_keys.
    DATA lt_v4_keys TYPE zcl_registry_helper=>tt_v4_keys.

    CLEAR: et_unpublished, et_generate_version.

    " Build both key tables in one pass
    LOOP AT it_registry INTO DATA(ls_registry).
      CASE ls_registry-GroupType.
        WHEN gc_group_type_v2.
          APPEND VALUE #(
            service_name     = ls_registry-GroupName
            service_version = ls_registry-VersionNo
          ) TO lt_v2_keys.
        WHEN gc_group_type_v4.
          APPEND VALUE #(
            group_name = ls_registry-GroupName
          ) TO lt_v4_keys.
      ENDCASE.
    ENDLOOP.

    DATA(lt_v2_hits) = zcl_registry_helper=>fetch_existing_v2( lt_v2_keys ).
    DATA(lt_v4_hits) = zcl_registry_helper=>fetch_existing_v4( lt_v4_keys ).

    " Classify into unpublished vs needs generation
    LOOP AT it_registry ASSIGNING FIELD-SYMBOL(<ls_registry>).
      CASE <ls_registry>-GroupType.
        WHEN gc_group_type_v2.
          IF zcl_registry_helper=>is_v2_found(
                 iv_service_name = <ls_registry>-GroupName
                 iv_version_no   = <ls_registry>-VersionNo
                 it_hits         = lt_v2_hits ) = abap_true.
            INSERT <ls_registry> INTO TABLE et_generate_version.
          ELSE.
            INSERT <ls_registry> INTO TABLE et_unpublished.
          ENDIF.
        WHEN gc_group_type_v4.
          IF zcl_registry_helper=>is_v4_found(
                iv_service_name = <ls_registry>-GroupName
                it_hits         = lt_v4_hits ) = abap_true.
            INSERT <ls_registry> INTO TABLE et_generate_version.
          ELSE.
            INSERT <ls_registry> INTO TABLE et_unpublished.
          ENDIF.
        WHEN OTHERS.
      ENDCASE.
    ENDLOOP.


  ENDMETHOD.


  METHOD process_unpublish.

    MODIFY ENTITIES OF zi_registry PRIVILEGED
      ENTITY registry
      UPDATE FIELDS ( status )
      WITH VALUE #(
          FOR gs_registry IN it_unpublished
          ( %key-GroupId = gs_registry-GroupId
            %data-status = gc_status_u ) )
      FAILED FINAL(it_failed)
      MAPPED FINAL(it_mapped)
      REPORTED FINAL(it_reported).

    COMMIT ENTITIES
        RESPONSE OF zi_registry
        FAILED   DATA(lt_commit_failed)
        REPORTED DATA(lt_commit_reported).

    CLEAR gt_logs.
    LOOP AT it_failed-registry INTO DATA(ls_unpub_failed).
      DATA(ls_unpub_src) = VALUE ty_registry(
        GroupId   = ls_unpub_failed-GroupId
        GroupName = COND #( WHEN line_exists( it_unpublished[ GroupId = ls_unpub_failed-GroupId ] )
                             THEN it_unpublished[ GroupId = ls_unpub_failed-GroupId ]-GroupName
                             ELSE space ) ).
      APPEND VALUE #(
        object_id      = ls_unpub_failed-GroupId
        object_id_type = zcl_log_registry=>gc_registry_type
        action_type    = zcl_log_registry=>gc_action_unpublish
        log_result     = zcl_log_registry=>gc_result_fail
        remarks        = |Unpublish for { ls_unpub_src-GroupName } fail: MODIFY rejected the status update|
        job_id        = gv_scan_job_id
      ) TO gt_logs.
    ENDLOOP.

    DATA(lt_unpub_ok) = it_unpublished.
    LOOP AT it_failed-registry INTO DATA(ls_unpub_failed2).
      DELETE lt_unpub_ok WHERE GroupId = ls_unpub_failed2-GroupId.
    ENDLOOP.

    IF lt_commit_failed IS NOT INITIAL.
      LOOP AT lt_unpub_ok INTO DATA(ls_unpub_uncertain).
        APPEND VALUE #(
          object_id      = ls_unpub_uncertain-GroupId
          object_id_type = zcl_log_registry=>gc_registry_type
          action_type    = zcl_log_registry=>gc_action_unpublish
          log_result     = zcl_log_registry=>gc_result_fail
          remarks        = |Unpublish for { ls_unpub_uncertain-GroupName } fail: COMMIT ENTITIES failed|
           job_id        = gv_scan_job_id
        ) TO gt_logs.
      ENDLOOP.

    ELSE.
      " ── Every row here is a confirmed P -> U status change:
      " ── count it into ChangeCount for the job header. ──
      gv_change_count = gv_change_count + lines( lt_unpub_ok ).

      LOOP AT lt_unpub_ok INTO DATA(ls_unpub_success).
        APPEND VALUE #(
          object_id      = ls_unpub_success-GroupId
          object_id_type = zcl_log_registry=>gc_registry_type
          action_type    = zcl_log_registry=>gc_action_unpublish
          log_result     = zcl_log_registry=>gc_result_success
          remarks        = |Unpublish for { ls_unpub_success-GroupName } successfully: service not found on gateway, status set to 'U'|
           job_id        = gv_scan_job_id
        ) TO gt_logs.
      ENDLOOP.
    ENDIF.

    DATA(lt_unpub_fail_only) = VALUE ztlogtask(
      FOR ls_log IN gt_logs
      WHERE ( log_result = zcl_log_registry=>gc_result_fail )
      ( ls_log )
    ).
    IF lt_unpub_fail_only IS NOT INITIAL.
      zcl_log_registry=>clear_log_tasks( ).
      zcl_log_registry=>write_log_fail( lt_unpub_fail_only ).
    ENDIF.

    DATA(lt_unpub_success_only) = VALUE ztlogtask(
      FOR ls_log IN gt_logs
      WHERE ( log_result = zcl_log_registry=>gc_result_success )
      ( ls_log )
    ).
    IF lt_unpub_success_only IS NOT INITIAL.
      zcl_log_registry=>register_log( lt_unpub_success_only ).
      zcl_log_registry=>write_log_success( ).
    ENDIF.

  ENDMETHOD.


  METHOD process_generate_version.

    LOOP AT it_generate_version INTO DATA(ls_gen).

      DATA lt_keys TYPE zcl_version_generator=>tt_registry_keys.
      CLEAR lt_keys.
      APPEND VALUE #( GroupId = ls_gen-GroupId ) TO lt_keys.

      DATA(lo_generator) = NEW zcl_version_generator( ).

      TRY.
          DATA(ls_gen_result) = lo_generator->generate( it_keys = lt_keys ).

          IF ls_gen_result-failed-registry IS NOT INITIAL.
            ROLLBACK ENTITIES.
            CLEAR gt_logs.
            APPEND VALUE #(
              object_id      = ls_gen-GroupId
              object_id_type = zcl_log_registry=>gc_registry_type
              action_type    = zcl_log_registry=>gc_action_create_version
              log_result     = zcl_log_registry=>gc_result_fail
              remarks        = |Generate Version for { ls_gen-GroupName } fail: persist reported a failed entity|
               job_id        = gv_scan_job_id
            ) TO gt_logs.
            zcl_log_registry=>clear_log_tasks( ).
            zcl_log_registry=>write_log_fail( gt_logs ).
            " ── No version was persisted for this registry — it stays
            " ── pending, so it counts toward RemainCount at finalize. ──
            CONTINUE.
          ENDIF.

          COMMIT ENTITIES
            RESPONSE OF zi_registry
            FAILED   DATA(lt_gen_commit_failed)
            REPORTED DATA(lt_gen_commit_reported).

          IF lt_gen_commit_failed IS NOT INITIAL.
            CLEAR gt_logs.
            APPEND VALUE #(
              object_id      = ls_gen-GroupId
              object_id_type = zcl_log_registry=>gc_registry_type
              action_type    = zcl_log_registry=>gc_action_create_version
              log_result     = zcl_log_registry=>gc_result_fail
              remarks        = |Generate Version for { ls_gen-GroupName } fail: COMMIT ENTITIES failed|
               job_id        = gv_scan_job_id
            ) TO gt_logs.
            zcl_log_registry=>clear_log_tasks( ).
            zcl_log_registry=>write_log_fail( gt_logs ).
            " ── Same as above: no version persisted, stays pending. ──
            CONTINUE.
          ENDIF.

          " ── Confirmed persisted (create + commit both succeeded):
          " ── count it into NewVersionCount for the job header. ──
          gv_new_version_count = gv_new_version_count + 1.

          CLEAR gt_logs.
          LOOP AT ls_gen_result-mapped-version INTO DATA(ls_new_version).
            APPEND VALUE #(
              object_id      = ls_new_version-VersionId
              object_id_type = zcl_log_registry=>gc_version_type
              action_type    = zcl_log_registry=>gc_action_create_version
              log_result     = zcl_log_registry=>gc_result_success
              remarks        = |Generate Version for { ls_gen-GroupName } successfully!|
               job_id        = gv_scan_job_id
            ) TO gt_logs.
          ENDLOOP.

          IF gt_logs IS INITIAL.
            APPEND VALUE #(
              object_id      = ls_gen-GroupId
              object_id_type = zcl_log_registry=>gc_registry_type
              action_type    = zcl_log_registry=>gc_action_create_version
              log_result     = zcl_log_registry=>gc_result_success
              remarks        = |Generate Version for { ls_gen-GroupName } successfully!|
             job_id        = gv_scan_job_id
            ) TO gt_logs.
          ENDIF.

          LOOP AT ls_gen_result-mapped-detail INTO DATA(ls_new_detail_rpt).
            APPEND VALUE #(
              object_id      = ls_new_detail_rpt-DetailId
              object_id_type = zcl_log_registry=>gc_detail_type
              action_type    = zcl_log_registry=>gc_action_create_version
              log_result     = zcl_log_registry=>gc_result_success
              remarks        = |Generate Detail{ ls_new_detail_rpt-DetailId } successfully!|
               job_id        = gv_scan_job_id
            ) TO gt_logs.
          ENDLOOP.

          zcl_log_registry=>register_log( gt_logs ).
          IF zcl_log_registry=>has_log_tasks( ).
            zcl_log_registry=>write_log_success( ).
          ENDIF.

        CATCH zcx_gsu26gp9 INTO DATA(lo_application_ex).
          ROLLBACK ENTITIES.
          CLEAR gt_logs.
          zcl_log_registry=>clear_log_tasks( ).
          APPEND VALUE #(
            object_id      = ls_gen-GroupId
            object_id_type = zcl_log_registry=>gc_registry_type
            action_type    = zcl_log_registry=>gc_action_create_version
            log_result     = zcl_log_registry=>gc_result_fail
            remarks        = |Generate Version for { ls_gen-GroupName } fail: { lo_application_ex->mv_detail }|
             job_id        = gv_scan_job_id
          ) TO gt_logs.
          zcl_log_registry=>write_log_fail( gt_logs ).
          " ── Exception path — no version persisted, stays pending. ──

      ENDTRY.

    ENDLOOP.

  ENDMETHOD.


  METHOD finalize_scan_job.

    GET TIME STAMP FIELD DATA(lv_now).

    " ── RemainCount = candidates that went into generate-version but
    " ── did NOT end up with a persisted version (rejected, commit
    " ── failure, or exception) — i.e. still pending next run. ──
    DATA(lv_remain_count) = lines( gt_generateVersion ) - gv_new_version_count.

    UPDATE zgp9_scan_job
       SET status            = @iv_status,
           finished_at       = @lv_now,
           total_registry    = @( lines( gt_registry ) ),
           change_count      = @gv_change_count,
           new_version_count = @gv_new_version_count
     WHERE scan_job_id = @gv_scan_job_id.

    IF sy-subrc <> 0.
      CLEAR gt_logs.
      APPEND VALUE #(
        object_id      = gv_scan_job_id
        object_id_type = zcl_log_registry=>gc_scanjob_type
        action_type    = zcl_log_registry=>gc_action_run_scan
        log_result     = zcl_log_registry=>gc_result_fail
        remarks        = |Scan Job { gv_scan_job_id } ran but header update to { iv_status } failed|
         job_id        = gv_scan_job_id
      ) TO gt_logs.
      zcl_log_registry=>clear_log_tasks( ).
      zcl_log_registry=>write_log_fail( gt_logs ).
    ELSE.
      COMMIT WORK.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
