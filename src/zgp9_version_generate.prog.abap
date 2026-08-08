REPORT zgp9_version_generate.

START-OF-SELECTION.

  DATA lv_scan_job_id TYPE zgp9_scan_job-scan_job_id.
  DATA lv_started_at   TYPE zgp9_scan_job-started_at.
  DATA lt_logs         TYPE ztlogtask.

  SELECT SINGLE scan_job_id
  FROM zgp9_scan_job
  WHERE status = 'R'
  INTO @DATA(lv_running_job).
    " CHECK RUNNING JOB
  IF sy-subrc = 0.
    zcl_log_registry=>clear_log_tasks( ).

    APPEND VALUE #(
      object_id      = lv_running_job
      object_id_type = zcl_log_registry=>gc_scanjob_type
      action_type    = zcl_log_registry=>gc_action_run_scan
      log_result     = zcl_log_registry=>gc_result_fail
      remarks        = |Run Scan rejected. Scan Job { lv_running_job } is still running.|
    ) TO lt_logs.

    zcl_log_registry=>write_log_fail( lt_logs ).
  ELSE.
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
  ENDIF.
