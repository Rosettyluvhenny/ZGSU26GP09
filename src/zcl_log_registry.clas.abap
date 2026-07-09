CLASS zcl_log_registry DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS:
      gc_action_register       TYPE char10 VALUE 'REGISTER',
      gc_action_create_version TYPE char10 VALUE 'CREATE',
      gc_action_download       TYPE char10 VALUE 'DOWNLOAD',
      gc_action_view           TYPE char10 VALUE 'VIEW',
      gc_action_compare        TYPE char10 VALUE 'COMPARE',
      gc_action_publish        TYPE char10 VALUE 'PUBLISH',
      gc_action_unpublish      TYPE char10 VALUE 'UNPUBLISH',
      gc_action_update      TYPE char10 VALUE 'UPDATE',
      gc_action_run_scan TYPE char10 VALUE 'RUNSCAN'.

    CONSTANTS:
      gc_result_success TYPE ZGP9_LOG_RES_DE VALUE 'SUCCESS',
      gc_result_fail    TYPE ZGP9_LOG_RES_DE VALUE 'FAIL'.

    CONSTANTS:
      gc_registry_type TYPE zgp9_log_type_de VALUE 'REGISTRY',
      gc_version_type TYPE zgp9_log_type_de VALUE 'VERSION',
      gc_detail_type TYPE zgp9_log_type_de VALUE 'DETAIL',
      gc_scanjob_type TYPE zgp9_log_type_de VALUE 'SCANJOB'.
    CLASS-METHODS write_log_success.

    CLASS-METHODS write_log_fail
      IMPORTING
        it_logs TYPE ztlogtask.
    CLASS-METHODS register_log
      IMPORTING
        it_log_entries TYPE ztlogtask.
    CLASS-METHODS clear_log_tasks.
    CLASS-METHODS get_and_clear_tasks
      RETURNING VALUE(rt_tasks) TYPE ztlogtask.

    CLASS-METHODS has_log_tasks
      RETURNING VALUE(rv_has_tasks) TYPE abap_bool.
  PRIVATE SECTION.
    CLASS-DATA mt_log_tasks TYPE ztlogtask.
ENDCLASS.

CLASS zcl_log_registry IMPLEMENTATION.
  METHOD register_log.
    APPEND LINES OF it_log_entries TO mt_log_tasks.
  ENDMETHOD.

  METHOD get_and_clear_tasks.
    rt_tasks = mt_log_tasks.
    CLEAR mt_log_tasks.
  ENDMETHOD.

  METHOD write_log_fail.
    CALL FUNCTION 'Z_WRITE_LOG' STARTING NEW TASK 'Z_LOG_WRITER'
      EXPORTING
        it_logs           = it_logs
      EXCEPTIONS
        log_insert_failed = 1
        OTHERS            = 2.
    CLEAR mt_log_tasks.
  ENDMETHOD.

  METHOD write_log_success.
    CALL FUNCTION 'Z_WRITE_LOG'
      EXPORTING
        it_logs           = mt_log_tasks
      EXCEPTIONS
        log_insert_failed = 1
        OTHERS            = 2.
    CLEAR mt_log_tasks.
  ENDMETHOD.
  METHOD has_log_tasks.
    rv_has_tasks = xsdbool( mt_log_tasks IS NOT INITIAL ).
  ENDMETHOD.

  METHOD clear_log_tasks.
    CLEAR mt_log_tasks.
  ENDMETHOD.

ENDCLASS.
