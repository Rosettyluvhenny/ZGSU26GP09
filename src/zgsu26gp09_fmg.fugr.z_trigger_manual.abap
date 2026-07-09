FUNCTION z_trigger_manual.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IV_TYPE) TYPE  ZGP9_TRGR_TY_DE OPTIONAL
*"     VALUE(IV_SCAN_JOB_ID) TYPE  ZGP9_SCAN_JOB-SCAN_JOB_ID
*"  EXCEPTIONS
*"      INSERT_FAIL
*"----------------------------------------------------------------------
.

 TRY.
      DATA(lo_scan_service) = NEW zcl_version_scan_service( iv_scan_job_id = iv_scan_job_id ).
      lo_scan_service->runscan( ).

    CATCH cx_root INTO DATA(lo_fatal_ex).
  ENDTRY.
ENDFUNCTION.
