*&---------------------------------------------------------------------*
*& Unit Test cho ZCL_PERMISSION_SERVICE
*&
*& - build_mapping (PRIVATE): pure data, không phụ thuộc user/role
*&   -> test được đầy đủ, dùng FRIENDS để truy cập vì method private.
*& - get_permissions (PUBLIC): dùng AUTHORITY-CHECK, kết quả phụ
*&   thuộc user đang chạy test và role thực tế trong hệ thống ->
*&   KHÔNG unit test được theo đúng nghĩa (vi phạm Independent/
*&   Repeatable). Chỉ viết được smoke test yếu.
*&---------------------------------------------------------------------*

CLASS ltcl_permission_service DEFINITION DEFERRED.
CLASS zcl_permission_service DEFINITION LOCAL FRIENDS ltcl_permission_service.
CLASS ltcl_permission_service DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS

  FRIENDS zcl_permission_service.

  PRIVATE SECTION.

    "==================================================================
    " Nhóm 1: build_mapping - pure data, test qua FRIENDS access
    "==================================================================
    METHODS:
      mapping_has_correct_count FOR TESTING,
      mapping_read_ok            FOR TESTING,
      mapping_create_ok          FOR TESTING,
      mapping_update_ok          FOR TESTING,
      mapping_version_gen_ok     FOR TESTING,
      mapping_version_cmp_ok     FOR TESTING,
      mapping_scanjob_ok         FOR TESTING,
      mapping_no_duplicates      FOR TESTING.

    "==================================================================
    " Nhóm 2: get_permissions - smoke test yếu
    "==================================================================
    METHODS:
      get_permissions_does_not_dump FOR TESTING,
      get_perms_only_known_values   FOR TESTING.

ENDCLASS.


CLASS ltcl_permission_service IMPLEMENTATION.

*----------------------------------------------------------------*
* NHÓM 1: build_mapping
*----------------------------------------------------------------*

  " NOTE: tổng số permission phải đúng 6 (khớp số lượng constant
  " gc_* khai báo trong class).
  METHOD mapping_has_correct_count.
    DATA(lt_mapping) = zcl_permission_service=>build_mapping( ).

    cl_abap_unit_assert=>assert_equals(
      exp = 6  act = lines( lt_mapping ) ).
  ENDMETHOD.

  METHOD mapping_read_ok.
    DATA(lt_mapping) = zcl_permission_service=>build_mapping( ).

    DATA(ls_entry) = VALUE #(
      lt_mapping[ permission = 'Registry.Read' ] OPTIONAL ).

    cl_abap_unit_assert=>assert_not_initial( act = ls_entry ).
    cl_abap_unit_assert=>assert_equals(
      exp = '03'  act = ls_entry-actvt ).
    cl_abap_unit_assert=>assert_initial( act = ls_entry-action ).
  ENDMETHOD.

  METHOD mapping_create_ok.
    DATA(lt_mapping) = zcl_permission_service=>build_mapping( ).

    DATA(ls_entry) = VALUE #(
      lt_mapping[ permission = 'Registry.Create' ] OPTIONAL ).

    cl_abap_unit_assert=>assert_not_initial( act = ls_entry ).
    cl_abap_unit_assert=>assert_equals(
      exp = '01'  act = ls_entry-actvt ).
  ENDMETHOD.

  METHOD mapping_update_ok.
    DATA(lt_mapping) = zcl_permission_service=>build_mapping( ).

    DATA(ls_entry) = VALUE #(
      lt_mapping[ permission = 'Registry.Update' ] OPTIONAL ).

    cl_abap_unit_assert=>assert_not_initial( act = ls_entry ).
    cl_abap_unit_assert=>assert_equals(
      exp = '02'  act = ls_entry-actvt ).
  ENDMETHOD.

  " NOTE: permission này có thêm field action - phải verify cả
  " actvt LẪN action, vì get_permissions rẽ nhánh AUTHORITY-CHECK
  " khác nhau tuỳ action có rỗng hay không.
  METHOD mapping_version_gen_ok.
    DATA(lt_mapping) = zcl_permission_service=>build_mapping( ).

    DATA(ls_entry) = VALUE #(
      lt_mapping[ permission = 'Version.Generate' ] OPTIONAL ).

    cl_abap_unit_assert=>assert_not_initial( act = ls_entry ).
    cl_abap_unit_assert=>assert_equals(
      exp = '16'  act = ls_entry-actvt ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'GEN_VRS'  act = ls_entry-action ).
  ENDMETHOD.

  METHOD mapping_version_cmp_ok.
    DATA(lt_mapping) = zcl_permission_service=>build_mapping( ).

    DATA(ls_entry) = VALUE #(
      lt_mapping[ permission = 'Version.Compare' ] OPTIONAL ).

    cl_abap_unit_assert=>assert_not_initial( act = ls_entry ).
    cl_abap_unit_assert=>assert_equals(
      exp = '03'  act = ls_entry-actvt ).
    cl_abap_unit_assert=>assert_initial( act = ls_entry-action ).
  ENDMETHOD.

  METHOD mapping_scanjob_ok.
    DATA(lt_mapping) = zcl_permission_service=>build_mapping( ).

    DATA(ls_entry) = VALUE #(
      lt_mapping[ permission = 'ScanJob.Execute' ] OPTIONAL ).

    cl_abap_unit_assert=>assert_not_initial( act = ls_entry ).
    cl_abap_unit_assert=>assert_equals(
      exp = '16'  act = ls_entry-actvt ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'RUN_JOB'  act = ls_entry-action ).
  ENDMETHOD.

  " NOTE: mỗi permission string chỉ được xuất hiện đúng 1 lần trong
  " mapping - tránh trường hợp copy-paste nhầm khi thêm permission
  " mới, gây AUTHORITY-CHECK bị gọi trùng hoặc bị ghi đè.
  METHOD mapping_no_duplicates.
    DATA(lt_mapping) = zcl_permission_service=>build_mapping( ).

    DATA(lt_unique) = lt_mapping.
    SORT lt_unique BY permission.
    DELETE ADJACENT DUPLICATES FROM lt_unique COMPARING permission.

    cl_abap_unit_assert=>assert_equals(
      exp = lines( lt_mapping )  act = lines( lt_unique ) ).
  ENDMETHOD.


*----------------------------------------------------------------*
* NHÓM 2: get_permissions
* KHÔNG thể assert kết quả cụ thể vì AUTHORITY-CHECK phụ thuộc
* user/role thực tế lúc chạy test.
*----------------------------------------------------------------*

  METHOD get_permissions_does_not_dump.
    TRY.
        zcl_permission_service=>get_permissions( ).
        cl_abap_unit_assert=>assert_true( abap_true ).
      CATCH cx_root INTO DATA(lx_error).
        cl_abap_unit_assert=>fail(
          |get_permissions raised unexpected exception: { lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  " NOTE: bất kể user hiện tại có quyền gì, mọi permission trả về
  " PHẢI nằm trong tập 6 permission đã định nghĩa trong build_mapping.
  METHOD get_perms_only_known_values.
    DATA(lt_known)  = zcl_permission_service=>build_mapping( ).
    DATA(lt_result) = zcl_permission_service=>get_permissions( ).

    LOOP AT lt_result INTO DATA(ls_result).
      DATA(lv_found) = xsdbool(
        line_exists( lt_known[ permission = ls_result-permission ] ) ).

      cl_abap_unit_assert=>assert_true(
        act = lv_found
        msg = |Permission '{ ls_result-permission }' không tồn tại trong build_mapping| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
