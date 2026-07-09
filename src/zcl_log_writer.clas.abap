CLASS zcl_log_writer DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " Action type constants
CONSTANTS:
  gc_action_register       TYPE char10 VALUE 'REGISTER',
  gc_action_create_version TYPE char10 VALUE 'CREATE',
  gc_action_download       TYPE char10 VALUE 'DOWNLOAD',
  gc_action_view           TYPE char10 VALUE 'VIEW',
  gc_action_compare        TYPE char10 VALUE 'COMPARE',
  gc_action_publish        TYPE char10 VALUE 'PUBLISH',
  gc_action_unpublish        TYPE char10 VALUE 'UNPUBLISH'
  .

    " Result — dùng actor_role để phân biệt
CONSTANTS:
  gc_result_success TYPE int1 VALUE 1,
  gc_result_error   TYPE int1 VALUE 2,
  gc_result_warning TYPE int1 VALUE 3.

CLASS-METHODS write_log
  IMPORTING iv_group_id  TYPE zodata_service_id_de
            iv_version_id TYPE char32  DEFAULT ''
            iv_detail TYPE char32 default ''
            iv_action_type TYPE char10
            iv_result      TYPE int1    DEFAULT 1
            iv_remarks     TYPE char255 DEFAULT ''
            iv_flag TYPE int1.

ENDCLASS.


CLASS zcl_log_writer IMPLEMENTATION.

  METHOD write_log.
        IF iv_flag = 1.
            CALL FUNCTION 'Z_LOG_WRITE' IN UPDATE TASK
              EXPORTING
                iv_group_id  = iv_group_id
                iv_version_id = iv_version_id
                iv_action_type = iv_action_type
                iv_detail = iv_detail
                iv_result      = iv_result
                iv_remarks     = iv_remarks.
        ELSE.
            CALL FUNCTION 'Z_LOG_WRITE' STARTING NEW TASK 'LOG_TASK'
              EXPORTING
                iv_group_id  = iv_group_id
                iv_version_id = iv_version_id
                iv_action_type = iv_action_type
                iv_detail = iv_detail
                iv_result      = iv_result
                iv_remarks     = iv_remarks.
        ENDIF.

  ENDMETHOD.

ENDCLASS.
