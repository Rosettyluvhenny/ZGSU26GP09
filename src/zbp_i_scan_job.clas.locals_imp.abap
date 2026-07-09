CLASS lsc_zi_scan_job DEFINITION INHERITING FROM cl_abap_behavior_saver.

  PROTECTED SECTION.

    METHODS save_modified REDEFINITION.

ENDCLASS.

CLASS lsc_zi_scan_job IMPLEMENTATION.

  METHOD save_modified.
    DATA(ls_modified) = create-scanjob[ 1 ].
    if ls_modified-ScanJobId is NOT initial.
       CALL FUNCTION 'Z_TRIGGER_MANUAL' STARTING NEW TASK 'SCAN_MANUAL'
          EXPORTING
            iv_scan_job_id = ls_modified-ScanJobId.
    endif.

    IF zcl_log_registry=>has_log_tasks( ) .
        zcl_log_registry=>write_log_success( ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.

CLASS lhc_ScanJob DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR ScanJob RESULT result.
    METHODS runScan FOR MODIFY
      IMPORTING keys FOR ACTION ScanJob~runScan RESULT result.

ENDCLASS.

CLASS lhc_ScanJob IMPLEMENTATION.


  METHOD get_global_authorizations.
    if requested_authorizations-%action-runScan = if_abap_behv=>mk-on.
        AUTHORITY-CHECK OBJECT 'Z_REGISTRY'
        ID 'ACTVT' FIELD '16' ID 'ZGP9ACTION' FIELD 'RUN_JOB'.
      result-%action-runScan = COND #( WHEN sy-subrc = 0
                                                 THEN if_abap_behv=>auth-allowed
                                                 ELSE if_abap_behv=>auth-unauthorized ).
    endif.
  ENDMETHOD.

  METHOD runScan.
   DATA lv_scan_job_id TYPE zgp9_scan_job-scan_job_id.
    DATA lv_started_at  TYPE zgp9_scan_job-started_at.

    LOOP AT keys INTO DATA(ls_key).

      " STEP 1: generate a unique execution id for this run
      TRY.
          lv_scan_job_id = cl_system_uuid=>create_uuid_x16_static( ).
        CATCH cx_uuid_error.
          CLEAR lv_scan_job_id.
      ENDTRY.

      GET TIME STAMP FIELD lv_started_at.

      " STEP 2: create the header, status 'R' = running. Everything else
      " is filled in later by the FM, dispatched from save_modified.
      MODIFY ENTITIES OF zi_scan_job IN LOCAL MODE
        ENTITY ScanJob
        CREATE
        FIELDS ( ScanJobId Status TriggerType StartedAt TriggeredBy )
        WITH VALUE #(
          ( %cid    = ls_key-%cid
              ScanJobId   = lv_scan_job_id
              Status      = 'R'
              TriggerType = 'M'
              StartedAt   = lv_started_at
              TriggeredBy = sy-uname
            )
          )
        MAPPED   DATA(ls_mapped)
        FAILED   DATA(ls_failed)
        REPORTED DATA(ls_reported).

      IF ls_failed-scanjob IS NOT INITIAL.
        APPEND VALUE #(
          %cid = ls_key-%cid
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-error
                   text     = 'Create Scan Job fail' )
        ) TO reported-scanjob.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-scanjob.
        CONTINUE.
      ENDIF.

      " STEP 3: read back the created row to populate the action RESULT
      READ TABLE ls_mapped-scanjob WITH KEY %cid = ls_key-%cid
           INTO DATA(ls_mapped_sj).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      READ ENTITIES OF zi_scan_job IN LOCAL MODE
        ENTITY ScanJob
        ALL FIELDS
        WITH VALUE #( ( %key = ls_mapped_sj-%key ) )
        RESULT DATA(lt_sj_rs).

      LOOP AT lt_sj_rs ASSIGNING FIELD-SYMBOL(<ls_sj>).
        APPEND VALUE #(
          %cid   = ls_key-%cid
          %param = CORRESPONDING #( <ls_sj> )
        ) TO result.
      ENDLOOP.

    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
