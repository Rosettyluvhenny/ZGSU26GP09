*&---------------------------------------------------------------*
*& Dán toàn bộ nội dung dưới đây vào include "Test Classes" của
*& zcl_email_helper_gp9 (ADT: chuột phải class → Insert Test Class,
*& hoặc mở include LCL_TEST /  Ctrl+Shift+F10 để chạy).
*&---------------------------------------------------------------*

" ── Khai báo friendship để test class truy cập được PRIVATE method ──
CLASS ltcl_email_helper DEFINITION DEFERRED.
CLASS zcl_email_helper_gp9 DEFINITION LOCAL FRIENDS ltcl_email_helper.

CLASS ltcl_email_helper DEFINITION FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.

    " ── validate_email ──────────────────────────────────────────
    METHODS valid_email_returns_true    FOR TESTING.
    METHODS missing_at_returns_false    FOR TESTING.
    METHODS missing_dot_after_at_false  FOR TESTING.
    METHODS at_at_the_end_returns_false FOR TESTING.
    METHODS multiple_at_signs_still_ok  FOR TESTING.
    METHODS dot_right_after_at_still_ok FOR TESTING.
    METHODS trailing_dot_still_ok       FOR TESTING.

    " ── split_recipients ────────────────────────────────────────
    METHODS split_by_semicolon         FOR TESTING.
    METHODS split_by_comma             FOR TESTING.
    METHODS split_trims_spaces         FOR TESTING.
    METHODS split_removes_empty_entries FOR TESTING.
    METHODS split_empty_returns_initial FOR TESTING.
    METHODS split_mixed_separators      FOR TESTING.
    METHODS split_only_separators_empty FOR TESTING.

    " ── escape_json_string ──────────────────────────────────────
    METHODS escape_double_quote        FOR TESTING.
    METHODS escape_backslash           FOR TESTING.
    METHODS escape_newline_and_tab     FOR TESTING.
    METHODS escape_plain_text_unchanged FOR TESTING.
    METHODS escape_combined_chars       FOR TESTING.
    METHODS escape_empty_string         FOR TESTING.
    METHODS escape_vietnamese_intact    FOR TESTING.

    " ── get_config_value (cần mock DB) ──────────────────────────
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.

    METHODS config_value_found         FOR TESTING.
    METHODS config_not_found_is_blank  FOR TESTING.
    METHODS config_value_trims_spaces  FOR TESTING.
    METHODS config_empty_value_blank   FOR TESTING.

ENDCLASS.


CLASS ltcl_email_helper IMPLEMENTATION.

*----------------------------------------------------------------*
* validate_email
*----------------------------------------------------------------*
  METHOD valid_email_returns_true.
    DATA(lv_result) = zcl_email_helper_gp9=>validate_email( 'user@test.com' ).
    cl_abap_unit_assert=>assert_true( lv_result ).
  ENDMETHOD.

  METHOD missing_at_returns_false.
    DATA(lv_result) = zcl_email_helper_gp9=>validate_email( 'usertest.com' ).
    cl_abap_unit_assert=>assert_false( lv_result ).
  ENDMETHOD.

  METHOD missing_dot_after_at_false.
    DATA(lv_result) = zcl_email_helper_gp9=>validate_email( 'user@testcom' ).
    cl_abap_unit_assert=>assert_false( lv_result ).
  ENDMETHOD.

  METHOD at_at_the_end_returns_false.
    " '@' là ký tự cuối cùng -> không còn phần domain để tìm dấu chấm
    DATA(lv_result) = zcl_email_helper_gp9=>validate_email( 'user@' ).
    cl_abap_unit_assert=>assert_false( lv_result ).
  ENDMETHOD.

  METHOD multiple_at_signs_still_ok.
    " Giới hạn của validate_email: chỉ tìm '@' ĐẦU TIÊN rồi kiểm tra có dấu
    " chấm phía sau, nên "a@b@c.com" (2 dấu @, sai định dạng thực tế) vẫn
    " được coi là hợp lệ. Test này ghi lại hành vi hiện tại (characterization
    " test) để không bị bất ngờ nếu sau này có người "sửa" mà không biết.
    DATA(lv_result) = zcl_email_helper_gp9=>validate_email( 'a@b@c.com' ).
    cl_abap_unit_assert=>assert_true( lv_result ).
  ENDMETHOD.

  METHOD dot_right_after_at_still_ok.
    " Giới hạn tương tự: "user@.com" (dấu chấm ngay sau @, thực tế không
    " phải email hợp lệ) vẫn pass vì hàm chỉ check "có dấu chấm sau @".
    DATA(lv_result) = zcl_email_helper_gp9=>validate_email( 'user@.com' ).
    cl_abap_unit_assert=>assert_true( lv_result ).
  ENDMETHOD.

  METHOD trailing_dot_still_ok.
    " "user@test." (kết thúc bằng dấu chấm) cũng vẫn pass vì cùng lý do trên.
    DATA(lv_result) = zcl_email_helper_gp9=>validate_email( 'user@test.' ).
    cl_abap_unit_assert=>assert_true( lv_result ).
  ENDMETHOD.

*----------------------------------------------------------------*
* split_recipients
*----------------------------------------------------------------*
  METHOD split_by_semicolon.
    DATA(lt_result) = zcl_email_helper_gp9=>split_recipients(
      'a@test.com;b@test.com;c@test.com' ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_result ) exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = lt_result[ 1 ] exp = 'a@test.com' ).
  ENDMETHOD.

  METHOD split_by_comma.
    DATA(lt_result) = zcl_email_helper_gp9=>split_recipients(
      'a@test.com,b@test.com' ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_result ) exp = 2 ).
  ENDMETHOD.

  METHOD split_trims_spaces.
    DATA(lt_result) = zcl_email_helper_gp9=>split_recipients(
      '  a@test.com ; b@test.com  ' ).

    cl_abap_unit_assert=>assert_equals( act = lt_result[ 1 ] exp = 'a@test.com' ).
    cl_abap_unit_assert=>assert_equals( act = lt_result[ 2 ] exp = 'b@test.com' ).
  ENDMETHOD.

  METHOD split_removes_empty_entries.
    DATA(lt_result) = zcl_email_helper_gp9=>split_recipients(
      'a@test.com;;b@test.com;' ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_result ) exp = 2 ).
  ENDMETHOD.

  METHOD split_empty_returns_initial.
    DATA(lt_result) = zcl_email_helper_gp9=>split_recipients( '' ).
    cl_abap_unit_assert=>assert_initial( lt_result ).
  ENDMETHOD.

  METHOD split_mixed_separators.
    " Trộn cả dấu phẩy lẫn dấu chấm phẩy trong cùng 1 chuỗi
    DATA(lt_result) = zcl_email_helper_gp9=>split_recipients(
      'a@test.com,b@test.com;c@test.com' ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_result ) exp = 3 ).
  ENDMETHOD.

  METHOD split_only_separators_empty.
    " Chuỗi chỉ toàn dấu phân cách, không có email nào thật sự
    DATA(lt_result) = zcl_email_helper_gp9=>split_recipients( ';,;,;' ).
    cl_abap_unit_assert=>assert_initial( lt_result ).
  ENDMETHOD.

*----------------------------------------------------------------*
* escape_json_string
*----------------------------------------------------------------*
  METHOD escape_double_quote.
    DATA(lv_result) = zcl_email_helper_gp9=>escape_json_string( `He said "hi"` ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_result
      exp = `He said \"hi\"` ).
  ENDMETHOD.

  METHOD escape_backslash.
    DATA(lv_result) = zcl_email_helper_gp9=>escape_json_string( `C:\temp` ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_result
      exp = `C:\\temp` ).
  ENDMETHOD.

  METHOD escape_newline_and_tab.
    DATA(lv_input) = `line1` && cl_abap_char_utilities=>newline &&
                      `line2` && cl_abap_char_utilities=>horizontal_tab && `end`.
    DATA(lv_result) = zcl_email_helper_gp9=>escape_json_string( lv_input ).

    cl_abap_unit_assert=>assert_equals(
      act = lv_result
      exp = `line1\nline2\tend` ).
  ENDMETHOD.

  METHOD escape_plain_text_unchanged.
    DATA(lv_result) = zcl_email_helper_gp9=>escape_json_string( `Registry Report` ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_result
      exp = `Registry Report` ).
  ENDMETHOD.

  METHOD escape_combined_chars.
    " Nhiều ký tự đặc biệt trộn lẫn trong 1 chuỗi: backslash, dấu ngoặc kép,
    " và xuống dòng - kiểm tra thứ tự escape không làm hỏng nhau
    DATA(lv_input) = `Config: C:\temp "ok"` && cl_abap_char_utilities=>newline && `end`.
    DATA(lv_result) = zcl_email_helper_gp9=>escape_json_string( lv_input ).

    cl_abap_unit_assert=>assert_equals(
      act = lv_result
      exp = `Config: C:\\temp \"ok\"` && `\n` && `end` ).
  ENDMETHOD.

  METHOD escape_empty_string.
    DATA(lv_result) = zcl_email_helper_gp9=>escape_json_string( `` ).
    cl_abap_unit_assert=>assert_initial( lv_result ).
  ENDMETHOD.

  METHOD escape_vietnamese_intact.
    " Chuỗi tiếng Việt không chứa ký tự đặc biệt JSON -> phải giữ nguyên
    DATA(lv_result) = zcl_email_helper_gp9=>escape_json_string( `Báo cáo đăng ký OData` ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_result
      exp = `Báo cáo đăng ký OData` ).
  ENDMETHOD.

*----------------------------------------------------------------*
* get_config_value (mock bảng ZGP9_MAIL_CONFIG)
*----------------------------------------------------------------*
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create(
      i_dependency_list = VALUE #( ( 'ZGP9_MAIL_CONFIG' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD config_value_found.
    DATA lt_config TYPE STANDARD TABLE OF zgp9_mail_config.

    APPEND VALUE #( config_id = 'API_KEY' config_value = 'SG.fake-key-123' )
      TO lt_config.
    go_env->insert_test_data( lt_config ).

    DATA(lv_result) = zcl_email_helper_gp9=>get_config_value( 'API_KEY' ).

    cl_abap_unit_assert=>assert_equals(
      act = lv_result
      exp = 'SG.fake-key-123' ).
  ENDMETHOD.

  METHOD config_not_found_is_blank.
    " Không insert data nào -> SELECT SINGLE sẽ subrc <> 0
    DATA(lv_result) = zcl_email_helper_gp9=>get_config_value( 'NOT_EXIST' ).

    cl_abap_unit_assert=>assert_initial( lv_result ).
  ENDMETHOD.

  METHOD config_value_trims_spaces.
    DATA lt_config TYPE STANDARD TABLE OF zgp9_mail_config.

    APPEND VALUE #( config_id = 'SENDER_NAME' config_value = '   OData Team   ' )
      TO lt_config.
    go_env->insert_test_data( lt_config ).

    DATA(lv_result) = zcl_email_helper_gp9=>get_config_value( 'SENDER_NAME' ).

    cl_abap_unit_assert=>assert_equals(
      act = lv_result
      exp = 'OData Team' ).
  ENDMETHOD.

  METHOD config_empty_value_blank.
    " Khác với "không tìm thấy record": ở đây record CÓ tồn tại nhưng
    " config_value rỗng - vẫn phải trả về rỗng để caller áp dụng fallback
    " (vd. send_via_sendgrid dùng default 'OData Registry System').
    DATA lt_config TYPE STANDARD TABLE OF zgp9_mail_config.

    APPEND VALUE #( config_id = 'SENDER_NAME' config_value = '' )
      TO lt_config.
    go_env->insert_test_data( lt_config ).

    DATA(lv_result) = zcl_email_helper_gp9=>get_config_value( 'SENDER_NAME' ).

    cl_abap_unit_assert=>assert_initial( lv_result ).
  ENDMETHOD.

ENDCLASS.
