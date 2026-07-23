*&---------------------------------------------------------------------*
*& Unit Test cho ZCL_LOG_REGISTRY
*& - register_log / get_and_clear_tasks / has_log_tasks / clear_log_tasks:
*&   pure state manipulation trên CLASS-DATA -> test được đầy đủ
*& - write_log_success / write_log_fail: gọi trực tiếp CALL FUNCTION
*&   'Z_WRITE_LOG' -> KHÔNG mock được, xem note cuối file
*&
*& Structure ZLOGTASK (row type của ZTLOGTASK):
*&   object_id      TYPE sysuuid_x16   NOT NULL
*&   object_id_type TYPE zgp9_log_type_de NOT NULL
*&   action_type    TYPE char2
*&   remarks        TYPE string
*&   log_result     TYPE zgp9_log_res_de
*&   job_id         TYPE sysuuid_x16
*&---------------------------------------------------------------------*
CLASS ltcl_log_registry DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS: setup.

    METHODS:
      register_single_entry          FOR TESTING RAISING cx_uuid_error,
      register_multiple_calls        FOR TESTING RAISING cx_uuid_error,
      get_and_clear_returns_all      FOR TESTING RAISING cx_uuid_error,
      get_and_clear_empties_buffer   FOR TESTING RAISING cx_uuid_error,
      has_log_tasks_false_when_empty FOR TESTING,
      has_log_tasks_true_when_filled FOR TESTING RAISING cx_uuid_error,
      clear_log_tasks_empties_buffer FOR TESTING RAISING cx_uuid_error.

ENDCLASS.


CLASS ltcl_log_registry IMPLEMENTATION.

  " NOTE: mt_log_tasks là CLASS-DATA (static) -> dùng chung cho mọi
  " test method. Clear trước mỗi test để đảm bảo Independent.
  METHOD setup.
    zcl_log_registry=>clear_log_tasks( ).
  ENDMETHOD.


  METHOD register_single_entry.
    DATA(lv_object_id) = cl_system_uuid=>create_uuid_x16_static( ).

    DATA: lt_input TYPE ztlogtask.
    APPEND VALUE #( object_id      = lv_object_id
                     object_id_type = zcl_log_registry=>gc_registry_type
                     action_type    = zcl_log_registry=>gc_action_create
                     log_result     = zcl_log_registry=>gc_result_success )
           TO lt_input.

    zcl_log_registry=>register_log( lt_input ).

    DATA(lt_result) = zcl_log_registry=>get_and_clear_tasks( ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( lt_result ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = lv_object_id  act = lt_result[ 1 ]-object_id ).
    cl_abap_unit_assert=>assert_equals(
      exp = zcl_log_registry=>gc_registry_type
      act = lt_result[ 1 ]-object_id_type ).
  ENDMETHOD.

  METHOD register_multiple_calls.
    DATA(lv_id_1) = cl_system_uuid=>create_uuid_x16_static( ).
    DATA(lv_id_2) = cl_system_uuid=>create_uuid_x16_static( ).

    DATA: lt_input_1 TYPE ztlogtask,
          lt_input_2 TYPE ztlogtask.

    APPEND VALUE #( object_id      = lv_id_1
                     object_id_type = zcl_log_registry=>gc_registry_type
                     action_type    = zcl_log_registry=>gc_action_create
                     log_result     = zcl_log_registry=>gc_result_success )
           TO lt_input_1.
    APPEND VALUE #( object_id      = lv_id_2
                     object_id_type = zcl_log_registry=>gc_version_type
                     action_type    = zcl_log_registry=>gc_action_create
                     log_result     = zcl_log_registry=>gc_result_success )
           TO lt_input_2.

    zcl_log_registry=>register_log( lt_input_1 ).
    zcl_log_registry=>register_log( lt_input_2 ).

    DATA(lt_result) = zcl_log_registry=>get_and_clear_tasks( ).

    cl_abap_unit_assert=>assert_equals(
      exp = 2  act = lines( lt_result ) ).
  ENDMETHOD.

  METHOD get_and_clear_returns_all.
    DATA(lv_object_id) = cl_system_uuid=>create_uuid_x16_static( ).

    DATA: lt_input TYPE ztlogtask.
    APPEND VALUE #( object_id      = lv_object_id
                     object_id_type = zcl_log_registry=>gc_detail_type
                     action_type    = zcl_log_registry=>gc_action_update
                     log_result     = zcl_log_registry=>gc_result_fail )
           TO lt_input.

    zcl_log_registry=>register_log( lt_input ).

    DATA(lt_result) = zcl_log_registry=>get_and_clear_tasks( ).

    cl_abap_unit_assert=>assert_equals(
      exp = zcl_log_registry=>gc_result_fail
      act = lt_result[ 1 ]-log_result ).
    cl_abap_unit_assert=>assert_equals(
      exp = zcl_log_registry=>gc_detail_type
      act = lt_result[ 1 ]-object_id_type ).
  ENDMETHOD.

  " NOTE: sau khi get_and_clear_tasks được gọi, buffer PHẢI rỗng
  " (drain behavior) - gọi lần 2 phải trả về rỗng.
  METHOD get_and_clear_empties_buffer.
    DATA(lv_object_id) = cl_system_uuid=>create_uuid_x16_static( ).

    DATA: lt_input TYPE ztlogtask.
    APPEND VALUE #( object_id      = lv_object_id
                     object_id_type = zcl_log_registry=>gc_registry_type
                     action_type    = zcl_log_registry=>gc_action_view
                     log_result     = zcl_log_registry=>gc_result_success )
           TO lt_input.

    zcl_log_registry=>register_log( lt_input ).
    zcl_log_registry=>get_and_clear_tasks( ).  " lần 1 - lấy hết

    DATA(lt_second_call) = zcl_log_registry=>get_and_clear_tasks( ). " lần 2

    cl_abap_unit_assert=>assert_initial( act = lt_second_call ).
  ENDMETHOD.

  METHOD has_log_tasks_false_when_empty.
    DATA(lv_has_tasks) = zcl_log_registry=>has_log_tasks( ).

    cl_abap_unit_assert=>assert_false( act = lv_has_tasks ).
  ENDMETHOD.

  METHOD has_log_tasks_true_when_filled.
    DATA(lv_object_id) = cl_system_uuid=>create_uuid_x16_static( ).

    DATA: lt_input TYPE ztlogtask.
    APPEND VALUE #( object_id      = lv_object_id
                     object_id_type = zcl_log_registry=>gc_version_type
                     action_type    = zcl_log_registry=>gc_action_compare
                     log_result     = zcl_log_registry=>gc_result_success )
           TO lt_input.

    zcl_log_registry=>register_log( lt_input ).

    DATA(lv_has_tasks) = zcl_log_registry=>has_log_tasks( ).

    cl_abap_unit_assert=>assert_true( act = lv_has_tasks ).
  ENDMETHOD.

  METHOD clear_log_tasks_empties_buffer.
    DATA(lv_object_id) = cl_system_uuid=>create_uuid_x16_static( ).

    DATA: lt_input TYPE ztlogtask.
    APPEND VALUE #( object_id      = lv_object_id
                     object_id_type = zcl_log_registry=>gc_registry_type
                     action_type    = zcl_log_registry=>gc_action_update
                     log_result     = zcl_log_registry=>gc_result_success )
           TO lt_input.

    zcl_log_registry=>register_log( lt_input ).
    zcl_log_registry=>clear_log_tasks( ).

    cl_abap_unit_assert=>assert_false(
      act = zcl_log_registry=>has_log_tasks( ) ).
  ENDMETHOD.

ENDCLASS.
