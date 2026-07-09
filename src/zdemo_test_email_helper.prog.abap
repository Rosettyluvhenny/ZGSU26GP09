REPORT zdemo_test_email_helper.

*----------------------------------------------------------------------*
* SELECTION SCREEN
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE tit1.
  PARAMETERS:
    p_to   TYPE string LOWER CASE,
    p_subj TYPE string LOWER CASE.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE tit2.
  PARAMETERS:
    p_base TYPE sysuuid_x16,   " Base version ID
    p_cmp  TYPE sysuuid_x16,   " Compare version ID
    p_ver  TYPE string DEFAULT 'V2',
    p_unch TYPE abap_bool AS CHECKBOX DEFAULT ' '.
SELECTION-SCREEN END OF BLOCK b2.

SELECTION-SCREEN BEGIN OF BLOCK b3 WITH FRAME TITLE tit3.
  PARAMETERS:
    p_demo TYPE abap_bool AS CHECKBOX DEFAULT 'X'. " Dùng HTML mẫu (không cần version)
SELECTION-SCREEN END OF BLOCK b3.

*----------------------------------------------------------------------*
INITIALIZATION.
  tit1   = 'Email Parameters'.
  tit2   = 'Compare Versions (bo check demo de dung)'.
  tit3   = 'Quick Test (HTML mau)'.
  p_to   = 'sapdevlupin09@gmail.com'.
  p_subj = 'OData Metadata Compare Report'.

*----------------------------------------------------------------------*
START-OF-SELECTION.

  " ── Validate bắt buộc ───────────────────────────────────────────
  IF p_to IS INITIAL.
    WRITE: / '[ERROR] Vui lòng điền To email.'.
    RETURN.
  ENDIF.

  DATA lv_html TYPE string.

  " ── Chế độ HTML mẫu ─────────────────────────────────────────────
  IF p_demo = abap_true.
    WRITE: / '[INFO] Dùng HTML mẫu...'.

    " Tạo compare result giả để test report builder
    DATA ls_mock TYPE zcl_gsu26_metadata_comparator=>ty_compare_result.
    ls_mock-base_version_id    = 'SRV_001 / GRP_01 [2024-01-01]'.
    ls_mock-compare_version_id = 'SRV_001 / GRP_01 [2024-06-01]'.
    ls_mock-odata_version      = 'V2'.
    ls_mock-added              = 3.
    ls_mock-removed            = 1.
    ls_mock-changed            = 2.
    ls_mock-unchanged          = 15.
    ls_mock-moved              = 1.
    ls_mock-renamed            = 0.
    ls_mock-type_changed       = 0.

    " Thêm struct diff mẫu
    APPEND VALUE #(
      name   = 'CustomerSet'
      ntype  = 'EntityType'
      status = 'added'
      indent = 0
      note   = 'New entity added'
    ) TO ls_mock-struct_diff.

    APPEND VALUE #(
      name   = 'Email'
      ntype  = 'Property'
      status = 'changed'
      indent = 1
      note   = 'Was: [MaxLength="50"] Now: [MaxLength="100"]'
    ) TO ls_mock-struct_diff.

    APPEND VALUE #(
      name   = 'OldEntity'
      ntype  = 'EntityType'
      status = 'removed'
      indent = 0
      note   = ''
    ) TO ls_mock-struct_diff.

    APPEND VALUE #(
      name   = 'PhoneNumber'
      ntype  = 'Property'
      status = 'deprecated'
      indent = 1
      note   = 'Nullable: false → true'
    ) TO ls_mock-struct_diff.

    " Thêm xml diff mẫu
    APPEND VALUE #(
      line_num = 1
      status   = 'added'
      content  = '<EntityType Name="CustomerSet">'
    ) TO ls_mock-xml_diff.

    APPEND VALUE #(
      line_num    = 5
      status      = 'added'
      content     = '<Property Name="Email" MaxLength="100"/>'
      old_content = '<Property Name="Email" MaxLength="50"/>'
    ) TO ls_mock-xml_diff.

    APPEND VALUE #(
      line_num = 10
      status   = 'removed'
      content  = '<EntityType Name="OldEntity">'
    ) TO ls_mock-xml_diff.

    " Build HTML từ mock result
    lv_html = zcl_gsu26_report_builder=>to_html(
      is_result         = ls_mock
      iv_show_unchanged = p_unch ).

  ELSE.
    " ── Chế độ thật: đọc từ DB ────────────────────────────────────
    IF p_base IS INITIAL OR p_cmp IS INITIAL.
      WRITE: / '[ERROR] Vui lòng nhập Base và Compare version ID.'.
      RETURN.
    ENDIF.

    IF p_base = p_cmp.
      WRITE: / '[WARN] Base và Compare giống nhau — sẽ không có sự khác biệt.'.
    ENDIF.

    " Đọc XML từ bảng
    DATA lv_base_xml    TYPE string.
    DATA lv_compare_xml TYPE string.
    DATA lv_base_id     TYPE string.
    DATA lv_cmp_id      TYPE string.

    PERFORM read_xml_from_table
      USING    p_base
      CHANGING lv_base_xml lv_base_id.

    PERFORM read_xml_from_table
      USING    p_cmp
      CHANGING lv_compare_xml lv_cmp_id.

    IF lv_base_xml IS INITIAL.
      WRITE: / '[ERROR] Không tìm thấy XML cho Base version.'.
      RETURN.
    ENDIF.

    IF lv_compare_xml IS INITIAL.
      WRITE: / '[ERROR] Không tìm thấy XML cho Compare version.'.
      RETURN.
    ENDIF.

    WRITE: / '[INFO] Base    :', lv_base_id.
    WRITE: / '[INFO] Compare :', lv_cmp_id.

    " So sánh
    WRITE: / '[INFO] Đang compare...'.
    DATA(ls_result) = zcl_gsu26_metadata_comparator=>compare(
      iv_base_xml      = lv_base_xml
      iv_compare_xml   = lv_compare_xml
      iv_base_id       = lv_base_id
      iv_compare_id    = lv_cmp_id
      iv_odata_version = p_ver ).

    IF ls_result-parse_error IS NOT INITIAL.
      WRITE: / '[ERROR] Parse lỗi:', ls_result-parse_error.
      RETURN.
    ENDIF.

    WRITE: / '[INFO] Compare xong:'.
    WRITE: /   '  Added    :', ls_result-added.
    WRITE: /   '  Removed  :', ls_result-removed.
    WRITE: /   '  Changed  :', ls_result-changed.
    WRITE: /   '  Unchanged:', ls_result-unchanged.

    " Build HTML
    WRITE: / '[INFO] Đang build HTML report...'.
    lv_html = zcl_gsu26_report_builder=>to_html(
      is_result         = ls_result
      iv_show_unchanged = p_unch ).
  ENDIF.

  " ── Gửi email (API Key + Sender tự đọc từ ZGP9_MAIL_CONFIG) ─────
  WRITE: /.
  WRITE: / 'Đang gửi qua SendGrid...'.
  WRITE: / '  To     :', p_to.
  WRITE: / '  Subject:', p_subj.
  WRITE: / '  HTML   :', strlen( lv_html ), 'chars'.
  WRITE: /.

  DATA(ls_send) = zcl_gsu26_email_helper=>send_via_sendgrid(
    iv_html       = lv_html
    iv_recipients = p_to
    iv_subject    = p_subj ).

  WRITE: / '══════════════════════════════════════════'.
  IF ls_send-success = abap_true.
    WRITE: / 'SUCCESS:', ls_send-message.
  ELSE.
    WRITE: / 'FAILED :', ls_send-message.
  ENDIF.
  IF ls_send-failed_recip IS NOT INITIAL.
    WRITE: / 'Invalid:', ls_send-failed_recip.
  ENDIF.
  WRITE: / '══════════════════════════════════════════'.

*----------------------------------------------------------------------*
* FORM: Đọc XML từ bảng ZGP9_VRS_DETAIL
*----------------------------------------------------------------------*
FORM read_xml_from_table
  USING    iv_version_id TYPE sysuuid_x16
  CHANGING cv_xml        TYPE string
           cv_display_id TYPE string.

  DATA ls_detail TYPE zgp9_vrs_detail.

  SELECT SINGLE *
    FROM zgp9_vrs_detail
    WHERE detail_id = @iv_version_id
    INTO @ls_detail.

  IF sy-subrc <> 0.
    cv_xml = ''. cv_display_id = ''.
    RETURN.
  ENDIF.

  TRY.
      cv_xml = cl_abap_codepage=>convert_from(
        source   = ls_detail-metadata_xml
        codepage = `UTF-8` ).

      " Strip BOM nếu có
      IF strlen( cv_xml ) >= 3.
        IF cv_xml(3) = cl_abap_char_utilities=>byte_order_mark_utf8.
          cv_xml = cv_xml+3.
        ENDIF.
      ENDIF.

    CATCH cx_sy_conversion_codepage.
      cv_xml = ''.
      RETURN.
  ENDTRY.

  cv_display_id = |{ ls_detail-service_def_id }/{ ls_detail-group_id }| &&
                  | [{ ls_detail-last_change_at }]|.
ENDFORM.
