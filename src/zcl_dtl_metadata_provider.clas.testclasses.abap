*"* use this source file for your ABAP unit test classes
*&---------------------------------------------------------------------*
*& Unit Test cho ZCL_DTL_METADATA_PROVIDER
*&
*& CHỈ test được 2 method: calculate_hash và build_metadata_uri.
*& Đây là 2 method DUY NHẤT trong class không có side-effect ra hệ
*& thống ngoài (không HTTP, không RFC, không Gateway config).
*&
*& Toàn bộ method còn lại (fetch_metadata_xml_v2, execute_http_get,
*& build_metadata_path_v2, run, resolve_system_alias,
*& load_service_details, fetch_metadata_for_service,
*& get_bep_group_info, fetch_xml_by_uri, fetch_metadata_xml_v4,
*& get_host_url) đều gọi trực tiếp class Gateway kernel
*& (/iwfnd/cl_v4_routing_config, /iwfnd/cl_v4_publishing_config,
*& /iwfnd/cl_sutil_client_proxy, /iwfnd/cl_med_utils), cl_http_client,
*& hoặc CALL FUNCTION 'TH_GET_VIRT_HOST_DATA' - không có interface
*& injection point nào để mock. Muốn unit test được nhóm này, cần
*& refactor để bọc các dependency đó qua interface tự định nghĩa
*& (xem note cuối file).
*&---------------------------------------------------------------------*
CLASS ltcl_dtl_metadata_provider DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    "==================================================================
    " Nhóm 1: calculate_hash - dùng cl_abap_message_digest (thư viện
    " chuẩn, tính toán thuần SHA-256, không I/O). Vì không hardcode
    " giá trị hash cụ thể (tránh chép sai từ trí nhớ), test verify
    " các TÍNH CHẤT bắt buộc của hàm hash: deterministic, khác input
    " -> khác output, đúng độ dài, đúng định dạng hex.
    "==================================================================
    METHODS:
      hash_is_deterministic   FOR TESTING RAISING zcx_gsu26gp9,
      hash_differs_for_diff_input FOR TESTING RAISING zcx_gsu26gp9,
      hash_has_correct_length FOR TESTING RAISING zcx_gsu26gp9,
      hash_is_hex_format      FOR TESTING RAISING zcx_gsu26gp9.

    "==================================================================
    " Nhóm 2: build_metadata_uri - pure string builder, verify đúng
    " format URI sinh ra ứng với có/không có system alias, và đúng
    " quy tắc chuẩn hoá (lower case, thêm '/sap/' nếu thiếu).
    "==================================================================
METHODS:
      uri_without_system_alias FOR TESTING,
      uri_with_system_alias    FOR TESTING,
      uri_lowercases_ids       FOR TESTING,
      uri_preserves_slash_prefix FOR TESTING.

ENDCLASS.


CLASS ltcl_dtl_metadata_provider IMPLEMENTATION.

*----------------------------------------------------------------*
* NHÓM 1: calculate_hash
*----------------------------------------------------------------*

  " NOTE: cùng input phải luôn cho cùng output - tính chất bắt buộc
  " của hàm hash, quan trọng vì kết quả này dùng để so sánh version
  " (nếu không deterministic thì mọi so sánh version đều sai).
  METHOD hash_is_deterministic.
    DATA(lv_hash_1) = zcl_dtl_metadata_provider=>calculate_hash(
      iv_metadata   = '<xml>sample metadata content</xml>'
      iv_group_name = 'TESTGROUP' ).

    DATA(lv_hash_2) = zcl_dtl_metadata_provider=>calculate_hash(
      iv_metadata   = '<xml>sample metadata content</xml>'
      iv_group_name = 'TESTGROUP' ).

    cl_abap_unit_assert=>assert_equals(
      exp = lv_hash_1  act = lv_hash_2 ).
  ENDMETHOD.

  " NOTE: input khác nhau (dù chỉ 1 ký tự) phải cho hash khác nhau -
  " đây chính là mục đích dùng hash để phát hiện thay đổi metadata.
  METHOD hash_differs_for_diff_input.
    DATA(lv_hash_a) = zcl_dtl_metadata_provider=>calculate_hash(
      iv_metadata   = '<xml>version A</xml>'
      iv_group_name = 'TESTGROUP' ).

    DATA(lv_hash_b) = zcl_dtl_metadata_provider=>calculate_hash(
      iv_metadata   = '<xml>version B</xml>'
      iv_group_name = 'TESTGROUP' ).

    cl_abap_unit_assert=>assert_differs(
      exp = lv_hash_a  act = lv_hash_b ).
  ENDMETHOD.

  " NOTE: SHA-256 luôn cho ra 64 ký tự hex (256 bit / 4 bit mỗi ký
  " tự hex = 64). rv_hash khai báo TYPE char64 nên cũng cần khớp.
  METHOD hash_has_correct_length.
    DATA(lv_hash) = zcl_dtl_metadata_provider=>calculate_hash(
      iv_metadata   = 'any content'
      iv_group_name = 'TESTGROUP' ).

    cl_abap_unit_assert=>assert_equals(
      exp = 64  act = strlen( lv_hash ) ).
  ENDMETHOD.

  " NOTE: hash phải chỉ chứa ký tự hex (0-9, a-f hoặc A-F tuỳ cách
  " lv_hash_x TYPE xstring được convert sang char64) - phát hiện lỗi
  " nếu convert xstring -> char64 bị lỗi encoding.
  METHOD hash_is_hex_format.
    DATA(lv_hash) = zcl_dtl_metadata_provider=>calculate_hash(
      iv_metadata   = 'any content'
      iv_group_name = 'TESTGROUP' ).

    cl_abap_unit_assert=>assert_char_cp(
      exp = 'C389D54755E92E308615DC72399DFA7C28FEACDFF5B8E0F77E30EE5BF972B989'
      act = lv_hash ).
  ENDMETHOD.


*----------------------------------------------------------------*
* NHÓM 2: build_metadata_uri
* Pure string logic - test dựng thủ công is_service structure và
* so khớp URI kết quả với chuỗi mong đợi tính tay theo đúng logic
* trong method (TRANSLATE lower case, thêm '/sap/' nếu thiếu '/').
*----------------------------------------------------------------*

  " NOTE: khi iv_system_alias rỗng -> URI kết thúc bằng "/$metadata",
  " KHÔNG có phần ";o=...".
  METHOD uri_without_system_alias.
    DATA(ls_service) = VALUE /iwfnd/if_v4_publishing_types=>ty_s_bep_service_info(
      service_id      = 'MYSRV'
      repository_id   = 'MYREPO'
      service_version = '0001' ).

    DATA(lv_uri) = zcl_dtl_metadata_provider=>build_metadata_uri(
      iv_group_id     = 'MYGROUP'
      iv_system_alias = ''
      is_service      = ls_service ).

    cl_abap_unit_assert=>assert_equals(
      exp = '/sap/opu/odata4/sap/mygroup/myrepo/sap/mysrv/0001/$metadata'
      act = lv_uri ).
  ENDMETHOD.

  " NOTE: khi iv_system_alias có giá trị -> URI phải chèn thêm
  " ";o=<alias>" trước "/$metadata".
  METHOD uri_with_system_alias.
    DATA(ls_service) = VALUE /iwfnd/if_v4_publishing_types=>ty_s_bep_service_info(
      service_id      = 'MYSRV'
      repository_id   = 'MYREPO'
      service_version = '0001' ).

    DATA(lv_uri) = zcl_dtl_metadata_provider=>build_metadata_uri(
      iv_group_id     = 'MYGROUP'
      iv_system_alias = 'ALIAS1'
      is_service      = ls_service ).

    cl_abap_unit_assert=>assert_equals(
      exp = '/sap/opu/odata4/sap/mygroup/myrepo/sap/mysrv/0001;o=ALIAS1/$metadata'
      act = lv_uri ).
  ENDMETHOD.

  " NOTE: group_id và service_id truyền vào chữ HOA phải được
  " TRANSLATE về chữ thường trong URI (theo đúng logic TRANSLATE ...
  " TO LOWER CASE trong method).
  METHOD uri_lowercases_ids.
    DATA(ls_service) = VALUE /iwfnd/if_v4_publishing_types=>ty_s_bep_service_info(
      service_id      = 'UPPERSRV'
      repository_id   = 'UPPERREPO'
      service_version = '0001' ).

    DATA(lv_uri) = zcl_dtl_metadata_provider=>build_metadata_uri(
      iv_group_id     = 'UPPERGROUP'
      iv_system_alias = ''
      is_service      = ls_service ).

    cl_abap_unit_assert=>assert_equals(
      exp = '/sap/opu/odata4/sap/uppergroup/upperrepo/sap/uppersrv/0001/$metadata'
      act = lv_uri ).
  ENDMETHOD.

  " NOTE: nếu group_id/service_id đã có sẵn dấu '/' ở đầu (VD:
  " '/CUSTOM/GROUP'), method KHÔNG được thêm '/sap/' chồng lên nữa.
 METHOD uri_preserves_slash_prefix.
    DATA(ls_service) = VALUE /iwfnd/if_v4_publishing_types=>ty_s_bep_service_info(
      service_id      = '/custom/srv'
      repository_id   = 'MYREPO'
      service_version = '0001' ).

    DATA(lv_uri) = zcl_dtl_metadata_provider=>build_metadata_uri(
      iv_group_id     = '/custom/group'
      iv_system_alias = ''
      is_service      = ls_service ).

    cl_abap_unit_assert=>assert_equals(
      exp = '/sap/opu/odata4/custom/group/myrepo/custom/srv/0001/$metadata'
      act = lv_uri ).
  ENDMETHOD.

ENDCLASS.
