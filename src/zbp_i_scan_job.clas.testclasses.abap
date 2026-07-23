" Put this local test class at the end of the ZI_SCAN_JOB behavior pool.
" The tests deliberately do not execute COMMIT ENTITIES, so save_modified
" cannot dispatch function module Z_TRIGGER_MANUAL.
CLASS ltc_zi_scan_job DEFINITION
  FINAL
  FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    CONSTANTS:
      gc_cid_1 TYPE string VALUE 'UT_SCAN_1',
      gc_cid_2 TYPE string VALUE 'UT_SCAN_2'.

    METHODS teardown.
    METHODS creates_manual_scan_job FOR TESTING.
    METHODS creates_unique_jobs     FOR TESTING.
ENDCLASS.


CLASS ltc_zi_scan_job IMPLEMENTATION.

  METHOD teardown.
    " Discard the transactional buffer. In particular, do not use COMMIT
    " ENTITIES here because that would execute the saver and start the FM.
    ROLLBACK ENTITIES.
  ENDMETHOD.


  METHOD creates_manual_scan_job.
    MODIFY ENTITIES OF zi_scan_job
      ENTITY ScanJob
      EXECUTE runScan FROM VALUE #(
        ( %cid = gc_cid_1 ) )
      RESULT   DATA(lt_result)
      FAILED   DATA(ls_failed)
      REPORTED DATA(ls_reported).

    cl_abap_unit_assert=>assert_initial(
      act = ls_failed
      msg = `runScan must not return FAILED` ).

    cl_abap_unit_assert=>assert_initial(
      act = ls_reported
      msg = `runScan must not report an error` ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1
      act = lines( lt_result )
      msg = `Exactly one scan job must be returned` ).

    READ TABLE lt_result INDEX 1 ASSIGNING FIELD-SYMBOL(<ls_result>).
    cl_abap_unit_assert=>assert_subrc( exp = 0 act = sy-subrc ).

    cl_abap_unit_assert=>assert_equals(
      exp = gc_cid_1
      act = <ls_result>-%cid
      msg = `The result must preserve the request CID` ).

    cl_abap_unit_assert=>assert_not_initial(
      act = <ls_result>-%param-ScanJobId
      msg = `A UUID must be generated` ).

    cl_abap_unit_assert=>assert_equals(
      exp = 'R'
      act = <ls_result>-%param-Status
      msg = `A new scan job must have running status` ).

    cl_abap_unit_assert=>assert_equals(
      exp = 'M'
      act = <ls_result>-%param-TriggerType
      msg = `runScan must create a manual scan` ).

    cl_abap_unit_assert=>assert_equals(
      exp = sy-uname
      act = <ls_result>-%param-TriggeredBy
      msg = `TriggeredBy must be the current user` ).

    cl_abap_unit_assert=>assert_not_initial(
      act = <ls_result>-%param-StartedAt
      msg = `StartedAt must be populated` ).
  ENDMETHOD.


  METHOD creates_unique_jobs.
    MODIFY ENTITIES OF zi_scan_job
      ENTITY ScanJob
      EXECUTE runScan FROM VALUE #(
        ( %cid = gc_cid_1 )
        ( %cid = gc_cid_2 ) )
      RESULT DATA(lt_result)
      FAILED DATA(ls_failed).

    cl_abap_unit_assert=>assert_initial(
      act = ls_failed
      msg = `Both scan jobs must be created` ).

    cl_abap_unit_assert=>assert_equals(
      exp = 2
      act = lines( lt_result )
      msg = `One result is required for every request` ).

    DATA lv_scan_job_id_1 TYPE zgp9_scan_job-scan_job_id.
    DATA lv_scan_job_id_2 TYPE zgp9_scan_job-scan_job_id.

    LOOP AT lt_result ASSIGNING FIELD-SYMBOL(<ls_result>).
      CASE <ls_result>-%cid.
        WHEN gc_cid_1.
          lv_scan_job_id_1 = <ls_result>-%param-ScanJobId.
        WHEN gc_cid_2.
          lv_scan_job_id_2 = <ls_result>-%param-ScanJobId.
      ENDCASE.
    ENDLOOP.

    cl_abap_unit_assert=>assert_not_initial( act = lv_scan_job_id_1 ).
    cl_abap_unit_assert=>assert_not_initial( act = lv_scan_job_id_2 ).

    cl_abap_unit_assert=>assert_differs(
      exp = lv_scan_job_id_1
      act = lv_scan_job_id_2
      msg = `Every scan execution must receive a unique UUID` ).
  ENDMETHOD.

ENDCLASS.
