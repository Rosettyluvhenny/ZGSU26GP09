*&---------------------------------------------------------------------*
*& Unit Test cho ZCL_COMPARE_ENGINE
*& - compare_attributes / compare_nodes : pure logic, không cần mock
*& - compare_versions : có SELECT DB (qua select_details) -> dùng
*&   SQL Test Double Framework (CL_OSQL_TEST_ENVIRONMENT) để cô lập DB
*&   (dữ liệu giả khai báo inline theo Cách 1, không tạo table type
*&   riêng trong Dictionary)
*&---------------------------------------------------------------------*
CLASS ltcl_compare_engine DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    " --- Setup cho phần có SQL Test Double (chỉ compare_versions cần) ---
    CLASS-DATA: environment TYPE REF TO if_osql_test_environment.

    CLASS-METHODS: class_setup.
    CLASS-METHODS: class_teardown.

    METHODS: setup.
    METHODS: teardown.

    "==================================================================
    " Nhóm 1: compare_attributes - pure logic, không phụ thuộc DB
    "==================================================================
    METHODS:
      attr_added        FOR TESTING,
      attr_modified     FOR TESTING,
      attr_deleted      FOR TESTING,
      attr_unchanged    FOR TESTING.

    "==================================================================
    " Nhóm 2: compare_nodes - pure logic, gọi nội bộ compare_attributes
    "==================================================================
    METHODS:
      node_added      FOR TESTING,
      node_deleted    FOR TESTING,
      node_modified   FOR TESTING,
      node_unchanged  FOR TESTING.

    "==================================================================
    " Nhóm 3: compare_versions - có SELECT DB -> cần SQL Test Double
    "==================================================================
    METHODS:
      unchanged_case      FOR TESTING RAISING cx_uuid_error,
      changed_case        FOR TESTING RAISING cx_uuid_error,
      deleted_case        FOR TESTING RAISING cx_uuid_error,
      added_case          FOR TESTING RAISING cx_uuid_error,
      empty_both_versions FOR TESTING RAISING cx_uuid_error,
      mixed_scenario      FOR TESTING RAISING cx_uuid_error.

ENDCLASS.


CLASS ltcl_compare_engine IMPLEMENTATION.

  " NOTE: class_setup chạy 1 lần duy nhất cho cả class test,
  " tạo double environment cho bảng ZGP9_VRS_DETAIL.
  METHOD class_setup.
    environment = cl_osql_test_environment=>create(
      i_dependency_list = VALUE #( ( 'ZGP9_VRS_DETAIL' ) ) ).
  ENDMETHOD.

  " NOTE: destroy double environment sau khi tất cả test chạy xong,
  " tránh ảnh hưởng test class khác.
  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.

  " NOTE: clear_doubles trước mỗi test để đảm bảo Independent
  " (test này không bị ảnh hưởng bởi dữ liệu test trước đó).
  METHOD setup.
    environment->clear_doubles( ).
  ENDMETHOD.

  METHOD teardown.
    environment->clear_doubles( ).
  ENDMETHOD.


*----------------------------------------------------------------*
* NHÓM 1: compare_attributes
* Method thuần logic (không SELECT), chỉ cần build input table
* và assert output - không cần setup/teardown DB.
*----------------------------------------------------------------*

  METHOD attr_added.
    DATA(lt_old) = VALUE zdattributett( ).
    DATA(lt_new) = VALUE zdattributett(
      ( name = 'MAXLENGTH' value = '10' ) ).

    DATA(lt_diff) = zcl_compare_engine=>compare_attributes(
      iv_semantic_id    = 'FIELD_A'
      it_old_attributes = lt_old
      it_new_attributes = lt_new ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( lt_diff ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'ADDED'  act = lt_diff[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals(
      exp = '10'  act = lt_diff[ 1 ]-new_value ).
  ENDMETHOD.

  METHOD attr_modified.
    DATA(lt_old) = VALUE zdattributett(
      ( name = 'MAXLENGTH' value = '10' ) ).
    DATA(lt_new) = VALUE zdattributett(
      ( name = 'MAXLENGTH' value = '20' ) ).

    DATA(lt_diff) = zcl_compare_engine=>compare_attributes(
      iv_semantic_id    = 'FIELD_A'
      it_old_attributes = lt_old
      it_new_attributes = lt_new ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( lt_diff ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'MODIFIED'  act = lt_diff[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals(
      exp = '10'  act = lt_diff[ 1 ]-old_value ).
    cl_abap_unit_assert=>assert_equals(
      exp = '20'  act = lt_diff[ 1 ]-new_value ).
  ENDMETHOD.

  METHOD attr_deleted.
    DATA(lt_old) = VALUE zdattributett(
      ( name = 'MAXLENGTH' value = '10' ) ).
    DATA(lt_new) = VALUE zdattributett( ).

    DATA(lt_diff) = zcl_compare_engine=>compare_attributes(
      iv_semantic_id    = 'FIELD_A'
      it_old_attributes = lt_old
      it_new_attributes = lt_new ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( lt_diff ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'DELETED'  act = lt_diff[ 1 ]-status ).
  ENDMETHOD.

  " NOTE: khẳng định KHÔNG có entry nào được append khi giá trị
  " không đổi. Đây là "diff-only" design -> nếu sau này có bug
  " append nhầm UNCHANGED, test này sẽ bắt được ngay.
  METHOD attr_unchanged.
    DATA(lt_old) = VALUE zdattributett(
      ( name = 'MAXLENGTH' value = '10' ) ).
    DATA(lt_new) = VALUE zdattributett(
      ( name = 'MAXLENGTH' value = '10' ) ).

    DATA(lt_diff) = zcl_compare_engine=>compare_attributes(
      iv_semantic_id    = 'FIELD_A'
      it_old_attributes = lt_old
      it_new_attributes = lt_new ).

    cl_abap_unit_assert=>assert_initial( act = lt_diff ).
  ENDMETHOD.


*----------------------------------------------------------------*
* NHÓM 2: compare_nodes
* Cũng thuần logic, nhưng có gọi nội bộ compare_attributes để xác
* định MODIFIED. Test node_modified gián tiếp verify sự liên kết
* giữa 2 method này.
*----------------------------------------------------------------*

  METHOD node_added.
    DATA(lt_old) = VALUE zdnodetreett( ).
    DATA(lt_new) = VALUE zdnodetreett(
      ( semantic_id = 'NODE_1' attributes = VALUE #( ) ) ).

    DATA(ls_diff) = zcl_compare_engine=>compare_nodes(
      it_old_nodes = lt_old
      it_new_nodes = lt_new ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( ls_diff-nodediff ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'ADDED'  act = ls_diff-nodediff[ 1 ]-status ).
  ENDMETHOD.

  METHOD node_deleted.
    DATA(lt_old) = VALUE zdnodetreett(
      ( semantic_id = 'NODE_1' attributes = VALUE #( ) ) ).
    DATA(lt_new) = VALUE zdnodetreett( ).

    DATA(ls_diff) = zcl_compare_engine=>compare_nodes(
      it_old_nodes = lt_old
      it_new_nodes = lt_new ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( ls_diff-nodediff ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'DELETED'  act = ls_diff-nodediff[ 1 ]-status ).
  ENDMETHOD.

  " NOTE: verify status = MODIFIED KHI VÀ CHỈ KHI attribute thay đổi,
  " đồng thời attributediff phải được nest đúng vào node tương ứng.
  METHOD node_modified.
    DATA(lt_old) = VALUE zdnodetreett(
      ( semantic_id = 'NODE_1'
        attributes  = VALUE #( ( name = 'MAXLENGTH' value = '10' ) ) ) ).
    DATA(lt_new) = VALUE zdnodetreett(
      ( semantic_id = 'NODE_1'
        attributes  = VALUE #( ( name = 'MAXLENGTH' value = '20' ) ) ) ).

    DATA(ls_diff) = zcl_compare_engine=>compare_nodes(
      it_old_nodes = lt_old
      it_new_nodes = lt_new ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( ls_diff-nodediff ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'MODIFIED'  act = ls_diff-nodediff[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( ls_diff-nodediff[ 1 ]-attributediff ) ).
  ENDMETHOD.

  " NOTE: node có mặt ở cả 2 bên và attribute giống hệt nhau ->
  " KHÔNG được xuất hiện trong nodediff (khác với node_modified).
  METHOD node_unchanged.
    DATA(lt_old) = VALUE zdnodetreett(
      ( semantic_id = 'NODE_1'
        attributes  = VALUE #( ( name = 'MAXLENGTH' value = '10' ) ) ) ).
    DATA(lt_new) = VALUE zdnodetreett(
      ( semantic_id = 'NODE_1'
        attributes  = VALUE #( ( name = 'MAXLENGTH' value = '10' ) ) ) ).

    DATA(ls_diff) = zcl_compare_engine=>compare_nodes(
      it_old_nodes = lt_old
      it_new_nodes = lt_new ).

    cl_abap_unit_assert=>assert_initial( act = ls_diff-nodediff ).
  ENDMETHOD.


*----------------------------------------------------------------*
* NHÓM 3: compare_versions
* Method này gọi select_details (private) -> có SELECT thật vào
* bảng ZGP9_VRS_DETAIL. Dùng CL_OSQL_TEST_ENVIRONMENT để nạp dữ
* liệu giả (insert_test_data), đảm bảo test không đụng DB thật
* (Repeatable + Independent).
*
* Dữ liệu giả khai báo INLINE (Cách 1): TYPE STANDARD TABLE OF
* zgp9_vrs_detail WITH EMPTY KEY - dùng trực tiếp structure gốc của
* bảng, không cần tạo table type riêng trong Dictionary. setup()/
* teardown() clear double mỗi test để tránh dữ liệu rò rỉ.
*----------------------------------------------------------------*

  METHOD unchanged_case.
    DATA(lv_base) = cl_system_uuid=>create_uuid_x16_static( ).
    DATA(lv_comp) = cl_system_uuid=>create_uuid_x16_static( ).

    DATA: lt_test_data TYPE STANDARD TABLE OF zgp9_vrs_detail WITH EMPTY KEY.
    lt_test_data = VALUE #(
      ( version_id = lv_base detail_id = '0001'
        service_def_id = 'SRV_A' service_hash = 'HASH_A' )
      ( version_id = lv_comp detail_id = '0002'
        service_def_id = 'SRV_A' service_hash = 'HASH_A' ) ).

    environment->insert_test_data( lt_test_data ).

    DATA(ls_result) = zcl_compare_engine=>compare_versions(
      iv_base_version = lv_base
      iv_comp_version = lv_comp ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( ls_result-unchange ) ).
    cl_abap_unit_assert=>assert_initial( act = ls_result-change ).
    cl_abap_unit_assert=>assert_initial( act = ls_result-differ ).
  ENDMETHOD.

  METHOD changed_case.
    DATA(lv_base) = cl_system_uuid=>create_uuid_x16_static( ).
    DATA(lv_comp) = cl_system_uuid=>create_uuid_x16_static( ).

    DATA: lt_test_data TYPE STANDARD TABLE OF zgp9_vrs_detail WITH EMPTY KEY.
    lt_test_data = VALUE #(
      ( version_id = lv_base detail_id = '0001'
        service_def_id = 'SRV_A' service_hash = 'HASH_A' )
      ( version_id = lv_comp detail_id = '0002'
        service_def_id = 'SRV_A' service_hash = 'HASH_B' ) ).

    environment->insert_test_data( lt_test_data ).

    DATA(ls_result) = zcl_compare_engine=>compare_versions(
      iv_base_version = lv_base
      iv_comp_version = lv_comp ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( ls_result-change ) ).
    cl_abap_unit_assert=>assert_initial( act = ls_result-unchange ).
  ENDMETHOD.

  " NOTE: service chỉ tồn tại ở base -> phải rơi vào "differ" với
  " changetype = DELETED, comparedetailid rỗng.
  METHOD deleted_case.
    DATA(lv_base) = cl_system_uuid=>create_uuid_x16_static( ).
    DATA(lv_comp) = cl_system_uuid=>create_uuid_x16_static( ).

    DATA: lt_test_data TYPE STANDARD TABLE OF zgp9_vrs_detail WITH EMPTY KEY.
    lt_test_data = VALUE #(
      ( version_id = lv_base detail_id = '0001'
        service_def_id = 'SRV_A' service_hash = 'HASH_A' ) ).

    environment->insert_test_data( lt_test_data ).

    DATA(ls_result) = zcl_compare_engine=>compare_versions(
      iv_base_version = lv_base
      iv_comp_version = lv_comp ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( ls_result-differ ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'DELETED'  act = ls_result-differ[ 1 ]-changetype ).
  ENDMETHOD.

  " NOTE: service chỉ tồn tại ở compare -> phải rơi vào "differ" với
  " changetype = ADDED, basedetailid rỗng.
  METHOD added_case.
    DATA(lv_base) = cl_system_uuid=>create_uuid_x16_static( ).
    DATA(lv_comp) = cl_system_uuid=>create_uuid_x16_static( ).

    DATA: lt_test_data TYPE STANDARD TABLE OF zgp9_vrs_detail WITH EMPTY KEY.
    lt_test_data = VALUE #(
      ( version_id = lv_comp detail_id = '0002'
        service_def_id = 'SRV_B' service_hash = 'HASH_B' ) ).

    environment->insert_test_data( lt_test_data ).

    DATA(ls_result) = zcl_compare_engine=>compare_versions(
      iv_base_version = lv_base
      iv_comp_version = lv_comp ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( ls_result-differ ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'ADDED'  act = ls_result-differ[ 1 ]-changetype ).
  ENDMETHOD.

  " NOTE: cả 2 version đều không có detail record nào (VD: service
  " vừa được đăng ký nhưng chưa parse xong XML). Không insert data
  " nào cả -> đảm bảo code không dump khi cả lt_base và lt_compare
  " đều rỗng, kết quả phải rỗng toàn bộ 3 table.
  METHOD empty_both_versions.
    DATA(lv_base) = cl_system_uuid=>create_uuid_x16_static( ).
    DATA(lv_comp) = cl_system_uuid=>create_uuid_x16_static( ).

    " Không insert test data -> cả 2 version rỗng trong DB double

    DATA(ls_result) = zcl_compare_engine=>compare_versions(
      iv_base_version = lv_base
      iv_comp_version = lv_comp ).

    cl_abap_unit_assert=>assert_initial( act = ls_result-unchange ).
    cl_abap_unit_assert=>assert_initial( act = ls_result-change ).
    cl_abap_unit_assert=>assert_initial( act = ls_result-differ ).
    cl_abap_unit_assert=>assert_equals(
      exp = lv_base  act = ls_result-baseversionid ).
    cl_abap_unit_assert=>assert_equals(
      exp = lv_comp  act = ls_result-compareversionid ).
  ENDMETHOD.

  " NOTE: mixed scenario - nhiều service cùng lúc rơi vào các trạng
  " thái khác nhau (UNCHANGED, CHANGED, DELETED, ADDED) trong CÙNG
  " 1 lần compare. Case dễ bắt lỗi thứ tự loop hoặc lỗi filter sai
  " (VD: service đã match rồi mà vẫn bị tính là ADDED do check sai
  " điều kiện line_exists).
  "
  " Dữ liệu:
  "   SRV_A: base=HASH_A, compare=HASH_A -> UNCHANGED
  "   SRV_B: base=HASH_B, compare=HASH_B_NEW -> CHANGED
  "   SRV_C: chỉ có ở base -> DELETED
  "   SRV_D: chỉ có ở compare -> ADDED
  METHOD mixed_scenario.
    DATA(lv_base) = cl_system_uuid=>create_uuid_x16_static( ).
    DATA(lv_comp) = cl_system_uuid=>create_uuid_x16_static( ).

    DATA: lt_test_data TYPE STANDARD TABLE OF zgp9_vrs_detail WITH EMPTY KEY.
    lt_test_data = VALUE #(
      ( version_id = lv_base detail_id = '0001'
        service_def_id = 'SRV_A' service_hash = 'HASH_A' )
      ( version_id = lv_comp detail_id = '0002'
        service_def_id = 'SRV_A' service_hash = 'HASH_A' )

      ( version_id = lv_base detail_id = '0003'
        service_def_id = 'SRV_B' service_hash = 'HASH_B' )
      ( version_id = lv_comp detail_id = '0004'
        service_def_id = 'SRV_B' service_hash = 'HASH_B_NEW' )

      ( version_id = lv_base detail_id = '0005'
        service_def_id = 'SRV_C' service_hash = 'HASH_C' )

      ( version_id = lv_comp detail_id = '0006'
        service_def_id = 'SRV_D' service_hash = 'HASH_D' ) ).

    environment->insert_test_data( lt_test_data ).

    DATA(ls_result) = zcl_compare_engine=>compare_versions(
      iv_base_version = lv_base
      iv_comp_version = lv_comp ).

    " Tổng số lượng đúng ở mỗi nhóm
    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( ls_result-unchange ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = 1  act = lines( ls_result-change ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = 2  act = lines( ls_result-differ ) ).

    " Đúng service_def_id ở từng nhóm
    cl_abap_unit_assert=>assert_equals(
      exp = 'SRV_A'  act = ls_result-unchange[ 1 ]-servicedefid ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'SRV_B'  act = ls_result-change[ 1 ]-servicedefid ).

    " differ chứa cả DELETED (SRV_C) và ADDED (SRV_D) - verify riêng từng loại
    DATA(ls_deleted) = VALUE #(
      ls_result-differ[ servicedefid = 'SRV_C' ] OPTIONAL ).
    DATA(ls_added) = VALUE #(
      ls_result-differ[ servicedefid = 'SRV_D' ] OPTIONAL ).

    cl_abap_unit_assert=>assert_not_initial( act = ls_deleted ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'DELETED'  act = ls_deleted-changetype ).

    cl_abap_unit_assert=>assert_not_initial( act = ls_added ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'ADDED'  act = ls_added-changetype ).
  ENDMETHOD.

ENDCLASS.
