FUNCTION z_write_log.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IT_LOGS) TYPE  ZTLOGTASK
*"  EXCEPTIONS
*"      LOG_INSERT_FAILED
*"----------------------------------------------------------------------
CHECK it_logs IS NOT INITIAL.

  DATA: lt_zgp9_log TYPE STANDARD TABLE OF zgp9_log,
        ls_zgp9_log TYPE zgp9_log,
        lv_ts       TYPE timestamp.

  GET TIME STAMP FIELD lv_ts.

  LOOP AT it_logs INTO DATA(ls_task).
    CLEAR ls_zgp9_log.

    TRY.
        ls_zgp9_log-log_id = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.

        CONTINUE.
    ENDTRY.

    ls_zgp9_log-object_id    = ls_task-object_id.
    ls_zgp9_log-object_id_type = ls_task-object_id_type.
    ls_zgp9_log-action_type = ls_task-action_type.
    ls_zgp9_log-remarks     = ls_task-remarks.
    ls_zgp9_log-log_result = ls_task-log_result.
    ls_zgp9_log-actor       = sy-uname.
    ls_zgp9_log-ip_address  = ' '.
    ls_zgp9_log-action_at   = lv_ts.
    ls_zgp9_log-job_id = ls_task-job_id.

    APPEND ls_zgp9_log TO lt_zgp9_log.
  ENDLOOP.


  IF lt_zgp9_log IS NOT INITIAL.
    INSERT zgp9_log FROM TABLE @lt_zgp9_log.
*     ACCEPTING DUPLICATE KEYS.

    IF sy-subrc <> 0.
      RAISE log_insert_failed.
    ENDIF.
  ENDIF.

ENDFUNCTION.
