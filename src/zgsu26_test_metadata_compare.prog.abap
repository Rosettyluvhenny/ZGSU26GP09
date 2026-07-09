*&---------------------------------------------------------------------*
*& Report  ZGSP09_TEST_METADATA_COMPARE
*& Mục đích: Test đơn giản so sánh metadata giữa 2 version
*&           dựa trên bảng ZGSP9_VRS_DETAIL + class ZCL_GSU26_METADATA_COMPARATOR
*&---------------------------------------------------------------------*
REPORT zgsp09_test_metadata_compare.
*----------------------------------------------------------------------*
*  SELECTION SCREEN
*  - Chọn Service Definition (để lọc đúng service)
*  - Chọn 2 detail_id (UUID hex) để so sánh
*  - Hoặc tự động lấy 2 version mới nhất theo service_def_id
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME.
  " Chọn theo service definition
  PARAMETERS: p_svcdef TYPE c LENGTH 30 OBLIGATORY.
  " Chọn Base version (detail_id dạng UUID hexa – 32 ký tự không dấu gạch)
  " Bỏ trống → tự động lấy version cũ nhất của service
  PARAMETERS: p_base   TYPE sysuuid_c32 LOWER CASE.
  " Chọn Compare version – bỏ trống → lấy version mới nhất
  PARAMETERS: p_cmp    TYPE sysuuid_c32 LOWER CASE.
  " OData version V2 / V4
  PARAMETERS: p_odata  TYPE char2 DEFAULT 'V2'.
  " Hiển thị cả node 'unchanged'?
  PARAMETERS: p_show_u TYPE abap_bool AS CHECKBOX DEFAULT abap_false.
SELECTION-SCREEN END OF BLOCK b1.
SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME.
  " Hoặc: liệt kê tất cả versions của service để user chọn
  PARAMETERS: p_list   TYPE abap_bool AS CHECKBOX DEFAULT abap_false.
SELECTION-SCREEN END OF BLOCK b2.
" (Text symbols được define qua SE38 > Goto > Text Elements — không gán trong code)
*----------------------------------------------------------------------*
*  TYPES
*----------------------------------------------------------------------*
TYPES:
  BEGIN OF ty_vrs_row,
    detail_id      TYPE sysuuid_x16,
    version_id     TYPE sysuuid_x16,
    service_def_id TYPE c LENGTH 30,
    service_hash   TYPE c LENGTH 64,
    metadata_xml   TYPE xstring,
    last_change_at TYPE abp_locinst_lastchange_tstmpl,
  END OF ty_vrs_row,
  tt_vrs_rows TYPE STANDARD TABLE OF ty_vrs_row WITH DEFAULT KEY.
*----------------------------------------------------------------------*
*  HELPER: convert XSTRING → string (UTF-8)
*----------------------------------------------------------------------*
FORM xstr_to_str
  USING    iv_xstr TYPE xstring
  CHANGING cv_str  TYPE string.
  cv_str = cl_abap_codepage=>convert_from(
    source   = iv_xstr
    codepage = `UTF-8` ).
ENDFORM.
*----------------------------------------------------------------------*
*  HELPER: convert UUID X16 → UUID C32 (hex string)
*----------------------------------------------------------------------*
FORM x16_to_c32
  USING    iv_x16 TYPE sysuuid_x16
  CHANGING cv_c32 TYPE sysuuid_c32.
  cv_c32 = |{ iv_x16 }|.
  TRANSLATE cv_c32 TO LOWER CASE.
ENDFORM.
*----------------------------------------------------------------------*
*  START-OF-SELECTION
*----------------------------------------------------------------------*
START-OF-SELECTION.
  "──────────────────────────────────────────────────────────────────
  " 1. Liệt kê versions nếu user check p_list
  "──────────────────────────────────────────────────────────────────
  IF p_list = abap_true.
    SELECT detail_id,
           version_id,
           service_def_id,
           last_change_at,
           service_hash
      FROM zgp9_vrs_detail
      WHERE service_def_id = @p_svcdef
      ORDER BY last_change_at ASCENDING
      INTO TABLE @DATA(lt_list).
    IF sy-subrc <> 0 OR lt_list IS INITIAL.
      WRITE: / '[INFO] Không tìm thấy version nào cho service:', p_svcdef.
      RETURN.
    ENDIF.
    WRITE: / '╔═ Available Versions for service:', p_svcdef, '═╗'.
    WRITE: / '  #   detail_id (hex32)              last_change_at'.
    WRITE: / '  ──  ────────────────────────────────  ─────────────────────────'.
    DATA lv_idx TYPE i VALUE 1.
    LOOP AT lt_list INTO DATA(ls_list).
      DATA lv_c32_list TYPE sysuuid_c32.
      PERFORM x16_to_c32 USING ls_list-detail_id CHANGING lv_c32_list.
      WRITE: / lv_idx, ' ', lv_c32_list, ls_list-last_change_at.
      lv_idx += 1.
    ENDLOOP.
    WRITE: / '╚══════════════════════════════════════════════════════╝'.
    RETURN.
  ENDIF.
  "──────────────────────────────────────────────────────────────────
  " 2. Đọc Base & Compare version từ DB
  "──────────────────────────────────────────────────────────────────
  DATA ls_base  TYPE ty_vrs_row.
  DATA ls_cmp   TYPE ty_vrs_row.
  IF p_base IS INITIAL OR p_cmp IS INITIAL.
    " Tự động lấy 2 version (cũ nhất = base, mới nhất = compare)
    DATA lt_auto TYPE tt_vrs_rows.
    SELECT detail_id,
           version_id,
           service_def_id,
           service_hash,
           metadata_xml,
           last_change_at
      FROM zgp9_vrs_detail
      WHERE service_def_id = @p_svcdef
      ORDER BY last_change_at ASCENDING
      INTO TABLE @lt_auto.
    IF lt_auto IS INITIAL.
      WRITE: / '[ERROR] Không tìm thấy dữ liệu cho service:', p_svcdef.
      RETURN.
    ENDIF.
    IF lines( lt_auto ) < 2.
      WRITE: / '[WARN] Chỉ có 1 version — không thể so sánh.'.
      WRITE: / '       Dùng checkbox "List" để xem version hiện có.'.
      RETURN.
    ENDIF.
    READ TABLE lt_auto INDEX 1                INTO ls_base.  " cũ nhất
    READ TABLE lt_auto INDEX lines( lt_auto ) INTO ls_cmp.   " mới nhất
    WRITE: / '[AUTO] Base    = version', 1, '(oldest)'.
    WRITE: / '[AUTO] Compare = version', lines( lt_auto ), '(latest)'.
  ELSE.
    " Convert C32 → X16 để query
    DATA lv_base_x16 TYPE sysuuid_x16.
    DATA lv_cmp_x16  TYPE sysuuid_x16.
    " SYSUUID_C32 (hex string 32 chars) → SYSUUID_X16 (binary 16 bytes)
    " ABAP hỗ trợ implicit C→X conversion với chuỗi hex
    TRY.
        lv_base_x16 = CONV sysuuid_x16( p_base ).
        lv_cmp_x16  = CONV sysuuid_x16( p_cmp ).
    CATCH cx_sy_conversion_error INTO DATA(lx_conv).
        WRITE: / '[ERROR] UUID không hợp lệ:', lx_conv->get_text( ).
        RETURN.
    ENDTRY.
    SELECT SINGLE detail_id,
                  version_id,
                  service_def_id,
                  service_hash,
                  metadata_xml,
                  last_change_at
      FROM zgp9_vrs_detail
      WHERE detail_id = @lv_base_x16
      INTO CORRESPONDING FIELDS OF @ls_base.
    IF sy-subrc <> 0.
      WRITE: / '[ERROR] Không tìm thấy Base detail_id:', p_base.
      RETURN.
    ENDIF.
    SELECT SINGLE detail_id,
                  version_id,
                  service_def_id,
                  service_hash,
                  metadata_xml,
                  last_change_at
      FROM zgp9_vrs_detail
      WHERE detail_id = @lv_cmp_x16
      INTO CORRESPONDING FIELDS OF @ls_cmp.
    IF sy-subrc <> 0.
      WRITE: / '[ERROR] Không tìm thấy Compare detail_id:', p_cmp.
      RETURN.
    ENDIF.
  ENDIF.
  "──────────────────────────────────────────────────────────────────
  " 3. Convert XSTRING metadata → string XML
  "──────────────────────────────────────────────────────────────────
  DATA lv_base_xml TYPE string.
  DATA lv_cmp_xml  TYPE string.
  PERFORM xstr_to_str USING ls_base-metadata_xml CHANGING lv_base_xml.
  PERFORM xstr_to_str USING ls_cmp-metadata_xml  CHANGING lv_cmp_xml.
  IF lv_base_xml IS INITIAL.
    WRITE: / '[ERROR] Base metadata_xml rỗng. Kiểm tra lại dữ liệu bảng.'.
    RETURN.
  ENDIF.
  IF lv_cmp_xml IS INITIAL.
    WRITE: / '[ERROR] Compare metadata_xml rỗng. Kiểm tra lại dữ liệu bảng.'.
    RETURN.
  ENDIF.
  "──────────────────────────────────────────────────────────────────
  " 4. Lấy ID string để display (dùng service_hash cho dễ nhìn)
  "──────────────────────────────────────────────────────────────────
  DATA lv_base_id TYPE string.
  DATA lv_cmp_id  TYPE string.
  DATA lv_base_c32 TYPE sysuuid_c32.
  DATA lv_cmp_c32  TYPE sysuuid_c32.
  PERFORM x16_to_c32 USING ls_base-detail_id CHANGING lv_base_c32.
  PERFORM x16_to_c32 USING ls_cmp-detail_id  CHANGING lv_cmp_c32.
  lv_base_id = |{ lv_base_c32 }  hash:{ ls_base-service_hash(8) }...|.
  lv_cmp_id  = |{ lv_cmp_c32 }  hash:{ ls_cmp-service_hash(8) }...|.
  "──────────────────────────────────────────────────────────────────
  " 5. Gọi class Compare
  "──────────────────────────────────────────────────────────────────
  WRITE: / '  Đang so sánh... Vui lòng chờ.'.
  DATA(ls_result) = zcl_gsu26_metadata_comparator=>compare(
    iv_base_xml      = lv_base_xml
    iv_compare_xml   = lv_cmp_xml
    iv_base_id       = lv_base_id
    iv_compare_id    = lv_cmp_id
    iv_odata_version = CONV string( p_odata ) ).
  "──────────────────────────────────────────────────────────────────
  " 6. In kết quả
  "──────────────────────────────────────────────────────────────────
  zcl_gsu26_metadata_comparator=>print(
    is_result        = ls_result
    iv_show_unchanged = p_show_u ).
  "──────────────────────────────────────────────────────────────────
  " 7. Thêm info về timestamps để tiện trace
  "──────────────────────────────────────────────────────────────────
  WRITE: /.
  WRITE: / '  Base    changed at :', ls_base-last_change_at.
  WRITE: / '  Compare changed at :', ls_cmp-last_change_at.
  WRITE: / '  Service def        :', ls_base-service_def_id.
