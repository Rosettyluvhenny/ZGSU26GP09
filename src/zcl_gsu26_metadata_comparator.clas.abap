CLASS zcl_gsu26_metadata_comparator DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      " ── Diff status enum ─────────────────────────────────────────
      " added       : có trong compare, không có trong base
      " removed     : có trong base, không có trong compare
      " changed     : cùng name/type nhưng attribute khác
      " unchanged   : hoàn toàn giống nhau
      " moved       : cùng key nhưng thứ tự (position) thay đổi
      " renamed     : name thay đổi nhưng cấu trúc con giống hệt
      " type_changed: ntype thay đổi (VD: Property → NavigationProperty)

      BEGIN OF ty_attribute_diff,
        attr_name  TYPE string,
        old_value  TYPE string,
        new_value  TYPE string,
      END OF ty_attribute_diff,
      tt_attr_diff TYPE STANDARD TABLE OF ty_attribute_diff WITH DEFAULT KEY,

      BEGIN OF ty_xml_diff_line,
        line_num    TYPE i,
        status      TYPE string,
        content     TYPE string,
        old_content TYPE string,
      END OF ty_xml_diff_line,
      tt_xml_diff TYPE STANDARD TABLE OF ty_xml_diff_line WITH DEFAULT KEY,

      BEGIN OF ty_struct_node,
        name       TYPE string,
        ntype      TYPE string,
        status     TYPE string,
        indent     TYPE i,
        note       TYPE string,
        position   TYPE i,
        attr_diffs TYPE tt_attr_diff,
      END OF ty_struct_node,
      tt_struct TYPE STANDARD TABLE OF ty_struct_node WITH DEFAULT KEY,

      BEGIN OF ty_xml_node,
        node_key  TYPE string,
        node_type TYPE string,
        node_name TYPE string,
        raw_line  TYPE string,
        line_num  TYPE i,
        position  TYPE i,
        attrs     TYPE string,
      END OF ty_xml_node,
      tt_xml_nodes TYPE STANDARD TABLE OF ty_xml_node WITH DEFAULT KEY,

      BEGIN OF ty_compare_result,
        base_version_id    TYPE string,
        compare_version_id TYPE string,
        odata_version      TYPE string,
        added              TYPE i,
        removed            TYPE i,
        changed            TYPE i,
        unchanged          TYPE i,
        moved              TYPE i,
        renamed            TYPE i,
        type_changed       TYPE i,
        struct_diff        TYPE tt_struct,
        xml_diff           TYPE tt_xml_diff,
        parse_error        TYPE string,
      END OF ty_compare_result.

    CLASS-METHODS compare
      IMPORTING iv_base_xml       TYPE string
                iv_compare_xml    TYPE string
                iv_base_id        TYPE string
                iv_compare_id     TYPE string
                iv_odata_version  TYPE string DEFAULT 'V2'
      RETURNING VALUE(rs_result)  TYPE ty_compare_result.

    CLASS-METHODS print
      IMPORTING is_result          TYPE ty_compare_result
                iv_show_unchanged  TYPE abap_bool DEFAULT abap_false.

  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_raw_attr,
        name  TYPE string,
        value TYPE string,
      END OF ty_raw_attr,
      tt_raw_attr TYPE STANDARD TABLE OF ty_raw_attr WITH DEFAULT KEY.

    CLASS-METHODS parse_structural
      IMPORTING iv_xml            TYPE string
                iv_odata_version  TYPE string
      RETURNING VALUE(rt_nodes)   TYPE tt_struct
      RAISING   zcx_gsu26gsp09.

    CLASS-METHODS parse_to_nodes
      IMPORTING iv_xml            TYPE string
                iv_odata_version  TYPE string
      RETURNING VALUE(rt_nodes)   TYPE tt_xml_nodes
      RAISING   zcx_gsu26gsp09.

    CLASS-METHODS diff_struct
      IMPORTING it_base           TYPE tt_struct
                it_compare        TYPE tt_struct
      RETURNING VALUE(rt_diff)    TYPE tt_struct.

    CLASS-METHODS diff_nodes
      IMPORTING it_base           TYPE tt_xml_nodes
                it_compare        TYPE tt_xml_nodes
      RETURNING VALUE(rt_diff)    TYPE tt_xml_diff.

    CLASS-METHODS get_element_tags
      IMPORTING iv_odata_version  TYPE string
      RETURNING VALUE(rt_tags)    TYPE string_table.

    CLASS-METHODS read_all_attributes
      IMPORTING io_el             TYPE REF TO if_ixml_element
      RETURNING VALUE(rt_attrs)   TYPE tt_raw_attr.

    CLASS-METHODS serialize_attrs
      IMPORTING it_attrs          TYPE tt_raw_attr
      RETURNING VALUE(rv_str)     TYPE string.

    " [FIX] Deserialize chuỗi note trở lại thành bảng attr để detect nullable/changed
    CLASS-METHODS parse_note_to_attrs
      IMPORTING iv_note           TYPE string
      RETURNING VALUE(rt_attrs)   TYPE tt_raw_attr.

    CLASS-METHODS diff_attributes
      IMPORTING it_old            TYPE tt_raw_attr
                it_new            TYPE tt_raw_attr
      RETURNING VALUE(rt_diffs)   TYPE tt_attr_diff.


    CLASS-METHODS xml_to_xstring
      IMPORTING iv_xml            TYPE string
      RETURNING VALUE(rv_xstr)    TYPE xstring.

    CLASS-METHODS get_icon
      IMPORTING iv_status         TYPE string
      RETURNING VALUE(rv_ico)     TYPE string.

ENDCLASS.


CLASS zcl_gsu26_metadata_comparator IMPLEMENTATION.


  METHOD compare.
    rs_result-base_version_id    = iv_base_id.
    rs_result-compare_version_id = iv_compare_id.
    rs_result-odata_version      = iv_odata_version.

    TRY.
        DATA(lt_base_struct)    = parse_structural( iv_xml = iv_base_xml    iv_odata_version = iv_odata_version ).
        DATA(lt_compare_struct) = parse_structural( iv_xml = iv_compare_xml iv_odata_version = iv_odata_version ).
        DATA(lt_base_nodes)     = parse_to_nodes(   iv_xml = iv_base_xml    iv_odata_version = iv_odata_version ).
        DATA(lt_compare_nodes)  = parse_to_nodes(   iv_xml = iv_compare_xml iv_odata_version = iv_odata_version ).
    CATCH zcx_gsu26gsp09 INTO DATA(lx_parse).
        rs_result-parse_error = lx_parse->mv_detail.
        IF rs_result-parse_error IS INITIAL.
          rs_result-parse_error = lx_parse->get_text( ).
        ENDIF.
        RETURN.
    ENDTRY.

    rs_result-struct_diff = diff_struct(
      it_base    = lt_base_struct
      it_compare = lt_compare_struct ).

    rs_result-xml_diff = diff_nodes(
      it_base    = lt_base_nodes
      it_compare = lt_compare_nodes ).

    LOOP AT rs_result-struct_diff ASSIGNING FIELD-SYMBOL(<n>).
      CASE <n>-status.
        WHEN 'added'.        rs_result-added        += 1.
        WHEN 'removed'.      rs_result-removed      += 1.
        WHEN 'changed'.      rs_result-changed      += 1.
        WHEN 'unchanged'.    rs_result-unchanged    += 1.
        WHEN 'moved'.        rs_result-moved        += 1.
        WHEN 'renamed'.      rs_result-renamed      += 1.
        WHEN 'type_changed'. rs_result-type_changed += 1.
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_element_tags.
    " [FIX] Thêm EntitySet + EntityContainer vào CẢ V2 lẫn V4
    IF iv_odata_version = 'V4'.
      rt_tags = VALUE #(
        ( `Schema` )             ( `EntityType` )         ( `Property` )
        ( `NavigationProperty` ) ( `Association` )        ( `FunctionImport` )
        ( `ComplexType` )        ( `Action` )             ( `ActionImport` )
        ( `TypeDefinition` )     ( `Term` )               ( `EnumType` )
        ( `Member` )             ( `Singleton` )          ( `EntitySet` )
        ( `EntityContainer` )
      ).
    ELSE.
      " V2: bổ sung EntitySet và EntityContainer
      rt_tags = VALUE #(
        ( `Schema` )             ( `EntityType` )         ( `Property` )
        ( `NavigationProperty` ) ( `Association` )        ( `FunctionImport` )
        ( `ComplexType` )        ( `EntitySet` )          ( `EntityContainer` )
      ).
    ENDIF.
  ENDMETHOD.


  METHOD xml_to_xstring.
    DATA lv_xml TYPE string.
    lv_xml = iv_xml.

    " 1. Loại bỏ khoảng trắng/xuống dòng dư thừa ở đầu chuỗi
    SHIFT lv_xml LEFT DELETING LEADING ` `.
    SHIFT lv_xml LEFT DELETING LEADING cl_abap_char_utilities=>cr_lf.
    SHIFT lv_xml LEFT DELETING LEADING cl_abap_char_utilities=>newline.
    SHIFT lv_xml LEFT DELETING LEADING cl_abap_char_utilities=>horizontal_tab.

    " 2. Tự động phát hiện và giải mã Base64 (nếu không bắt đầu bằng '<')
    IF lv_xml IS NOT INITIAL AND lv_xml(1) <> '<'.
      DATA(lv_decoded) = cl_http_utility=>decode_base64( lv_xml ).
      DATA(lv_test) = lv_decoded.
      SHIFT lv_test LEFT DELETING LEADING ` `.
      SHIFT lv_test LEFT DELETING LEADING cl_abap_char_utilities=>cr_lf.
      SHIFT lv_test LEFT DELETING LEADING cl_abap_char_utilities=>newline.
      SHIFT lv_test LEFT DELETING LEADING cl_abap_char_utilities=>horizontal_tab.
      IF lv_test IS NOT INITIAL AND lv_test(1) = '<'.
        lv_xml = lv_decoded.
      ENDIF.
    ENDIF.

    " 3. Convert sang UTF-8 XSTRING
    rv_xstr = cl_abap_codepage=>convert_to(
      source   = lv_xml
      codepage = `UTF-8` ).

    " 4. Loại bỏ UTF-8 BOM (EF BB BF)
    IF xstrlen( rv_xstr ) >= 3 AND rv_xstr(3) = 'EFBBBF'.
      rv_xstr = rv_xstr+3.
    ENDIF.

    " 5. Loại bỏ byte rỗng/khoảng trắng đầu
    WHILE xstrlen( rv_xstr ) > 0 AND
          ( rv_xstr(1) = '20' OR rv_xstr(1) = '09' OR
            rv_xstr(1) = '0D' OR rv_xstr(1) = '0A' ).
      rv_xstr = rv_xstr+1.
    ENDWHILE.
  ENDMETHOD.


  METHOD read_all_attributes.
    DATA(lo_attrs) = io_el->get_attributes( ).
    IF lo_attrs IS INITIAL. RETURN. ENDIF.
    DATA(lv_len) = lo_attrs->get_length( ).
    DATA lv_i TYPE i.
    WHILE lv_i < lv_len.
      DATA(lo_attr) = lo_attrs->get_item( lv_i ).
      IF lo_attr IS NOT INITIAL.
        APPEND VALUE #(
          name  = lo_attr->get_name( )
          value = lo_attr->get_value( )
        ) TO rt_attrs.
      ENDIF.
      lv_i += 1.
    ENDWHILE.
    SORT rt_attrs BY name.
  ENDMETHOD.


  METHOD serialize_attrs.
    LOOP AT it_attrs INTO DATA(ls_a).
      rv_str = rv_str && ls_a-name && `="` && ls_a-value && `" `.
    ENDLOOP.
  ENDMETHOD.


  METHOD parse_note_to_attrs.
    " [NEW] Deserialize chuỗi note dạng: key1="val1" key2="val2" ...
    " thành bảng tt_raw_attr để dùng trong diff_attributes / detect_nullable_shift
    DATA lv_rest  TYPE string.
    DATA lv_name  TYPE string.
    DATA lv_val   TYPE string.
    DATA lv_pos   TYPE i.
    DATA lv_pos2  TYPE i.

    lv_rest = iv_note.
    WHILE lv_rest IS NOT INITIAL.
      " Tìm ="
      lv_pos = find( val = lv_rest sub = `="` ).
      IF lv_pos < 0. EXIT. ENDIF.

      " Lấy tên attribute (bỏ khoảng trắng)
      lv_name = substring( val = lv_rest len = lv_pos ).
      CONDENSE lv_name NO-GAPS.
      IF lv_name IS INITIAL. EXIT. ENDIF.

      " Bỏ qua phần `name="`
      lv_rest = substring( val = lv_rest off = lv_pos + 2 ).

      " Tìm dấu đóng "
      lv_pos2 = find( val = lv_rest sub = `"` ).
      IF lv_pos2 < 0. EXIT. ENDIF.

      lv_val  = substring( val = lv_rest len = lv_pos2 ).
      APPEND VALUE #( name = lv_name value = lv_val ) TO rt_attrs.

      " Tiếp tục với phần còn lại
      lv_rest = substring( val = lv_rest off = lv_pos2 + 1 ).
      SHIFT lv_rest LEFT DELETING LEADING ` `.
    ENDWHILE.
  ENDMETHOD.


  METHOD diff_attributes.
    LOOP AT it_old INTO DATA(ls_old).
      READ TABLE it_new WITH KEY name = ls_old-name INTO DATA(ls_new).
      IF sy-subrc = 0.
        IF ls_old-value <> ls_new-value.
          APPEND VALUE #(
            attr_name = ls_old-name
            old_value = ls_old-value
            new_value = ls_new-value
          ) TO rt_diffs.
        ENDIF.
      ELSE.
        APPEND VALUE #(
          attr_name = ls_old-name
          old_value = ls_old-value
          new_value = '[REMOVED]'
        ) TO rt_diffs.
      ENDIF.
    ENDLOOP.
    LOOP AT it_new INTO DATA(ls_new2).
      READ TABLE it_old WITH KEY name = ls_new2-name TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        APPEND VALUE #(
          attr_name = ls_new2-name
          old_value = '[NEW]'
          new_value = ls_new2-value
        ) TO rt_diffs.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.




  METHOD parse_structural.
    DATA(lv_xstr) = xml_to_xstring( iv_xml ).

    IF lv_xstr IS INITIAL.
      RAISE EXCEPTION TYPE zcx_gsu26gsp09
        EXPORTING iv_detail = 'XML content is empty (Không có dữ liệu metadata XML trong DB)'.
    ENDIF.

    DATA(lo_ixml)   = cl_ixml=>create( ).
    DATA(lo_doc)    = lo_ixml->create_document( ).
    DATA(lo_sf)     = lo_ixml->create_stream_factory( ).
    DATA(lo_in)     = lo_sf->create_istream_xstring( string = lv_xstr ).
    DATA(lo_parser) = lo_ixml->create_parser(
      stream_factory = lo_sf
      istream        = lo_in
      document       = lo_doc ).

    IF lo_parser->parse( ) <> 0.
      DATA(lv_detail) = |XML parse error in parse_structural|.
      IF lo_parser->num_errors( ) > 0.
        DATA(lo_err) = lo_parser->get_error( 0 ).
        lv_detail = |{ lv_detail }: { lo_err->get_reason( ) }| &&
                    | (Line { lo_err->get_line( ) }, Col { lo_err->get_column( ) })|.
      ENDIF.
      RAISE EXCEPTION TYPE zcx_gsu26gsp09
        EXPORTING iv_detail = lv_detail.
    ENDIF.

    DATA(lt_tags)   = get_element_tags( iv_odata_version ).
    DATA(lo_iter)   = lo_doc->create_iterator( ).
    DATA(lo_node)   = lo_iter->get_next( ).
    DATA lv_position TYPE i.
    DATA lv_last_parent TYPE string.

    WHILE lo_node IS NOT INITIAL.
      IF lo_node->get_type( ) <> if_ixml_node=>co_node_element.
        lo_node = lo_iter->get_next( ).
        CONTINUE.
      ENDIF.

      DATA(lv_nname) = lo_node->get_name( ).
      READ TABLE lt_tags WITH KEY table_line = lv_nname TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        lo_node = lo_iter->get_next( ).
        CONTINUE.
      ENDIF.

      DATA(lo_el)    = CAST if_ixml_element( lo_node ).
      DATA(lv_ename) = lo_el->get_attribute( 'Name' ).
      IF lv_ename IS INITIAL.
        lo_node = lo_iter->get_next( ).
        CONTINUE.
      ENDIF.

      " Lấy tên Node cha để tạo path định danh duy nhất (tránh trùng tên giữa các EntityType)
      DATA(lo_parent)      = lo_node->get_parent( ).
      DATA lv_parent_name  TYPE string.
      CLEAR lv_parent_name.
      IF lo_parent IS NOT INITIAL AND lo_parent->get_type( ) = if_ixml_node=>co_node_element.
        DATA(lo_parent_el) = CAST if_ixml_element( lo_parent ).
        lv_parent_name = lo_parent_el->get_attribute( 'Name' ).
        IF lv_parent_name IS INITIAL.
          lv_parent_name = lo_parent_el->get_attribute( 'Namespace' ).
        ENDIF.
      ENDIF.

      DATA(lv_display_name) = COND string(
        WHEN lv_parent_name IS NOT INITIAL
        THEN |{ lv_parent_name }/{ lv_ename }|
        ELSE lv_ename ).

      DATA(lt_attrs) = read_all_attributes( lo_el ).
      DELETE lt_attrs WHERE name = `Name`.
      DATA(lv_note)  = serialize_attrs( lt_attrs ).

      IF lv_parent_name <> lv_last_parent.
        lv_position = 0.
        lv_last_parent = lv_parent_name.
      ENDIF.
      lv_position += 1.
      DATA(lv_indent) = COND i(
        WHEN lv_nname = 'Property'
          OR lv_nname = 'NavigationProperty'
          OR lv_nname = 'Member'
        THEN 1
        ELSE 0 ).

      APPEND VALUE ty_struct_node(
        name     = lv_display_name
        ntype    = lv_nname
        status   = 'unchanged'
        indent   = lv_indent
        note     = lv_note
        position = lv_position
      ) TO rt_nodes.

      lo_node = lo_iter->get_next( ).
    ENDWHILE.
  ENDMETHOD.


  METHOD parse_to_nodes.
    DATA(lv_xstr) = xml_to_xstring( iv_xml ).

    IF lv_xstr IS INITIAL.
      RAISE EXCEPTION TYPE zcx_gsu26gsp09
        EXPORTING iv_detail = 'XML content is empty (Không có dữ liệu metadata XML trong DB)'.
    ENDIF.

    DATA(lo_ixml)   = cl_ixml=>create( ).
    DATA(lo_doc)    = lo_ixml->create_document( ).
    DATA(lo_sf)     = lo_ixml->create_stream_factory( ).
    DATA(lo_in)     = lo_sf->create_istream_xstring( string = lv_xstr ).
    DATA(lo_parser) = lo_ixml->create_parser(
      stream_factory = lo_sf
      istream        = lo_in
      document       = lo_doc ).

    IF lo_parser->parse( ) <> 0.
      DATA(lv_detail) = |XML parse error in parse_to_nodes|.
      IF lo_parser->num_errors( ) > 0.
        DATA(lo_err) = lo_parser->get_error( 0 ).
        lv_detail = |{ lv_detail }: { lo_err->get_reason( ) }| &&
                    | (Line { lo_err->get_line( ) }, Col { lo_err->get_column( ) })|.
      ENDIF.
      RAISE EXCEPTION TYPE zcx_gsu26gsp09
        EXPORTING iv_detail = lv_detail.
    ENDIF.

    DATA(lt_tags)   = get_element_tags( iv_odata_version ).
    DATA(lo_iter)   = lo_doc->create_iterator( ).
    DATA(lo_node)   = lo_iter->get_next( ).
    DATA lv_line_num TYPE i.
    DATA lv_position TYPE i.
    DATA lv_last_parent TYPE string.

    WHILE lo_node IS NOT INITIAL.
      IF lo_node->get_type( ) <> if_ixml_node=>co_node_element.
        lo_node = lo_iter->get_next( ).
        CONTINUE.
      ENDIF.

      DATA(lv_nname2) = lo_node->get_name( ).
      READ TABLE lt_tags WITH KEY table_line = lv_nname2 TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        lo_node = lo_iter->get_next( ).
        CONTINUE.
      ENDIF.

      DATA(lo_el2)    = CAST if_ixml_element( lo_node ).
      DATA(lv_ename2) = lo_el2->get_attribute( 'Name' ).
      IF lv_ename2 IS INITIAL.
        lo_node = lo_iter->get_next( ).
        CONTINUE.
      ENDIF.

      " Lấy tên Node cha để tạo key duy nhất
      DATA(lo_parent2)      = lo_node->get_parent( ).
      DATA lv_parent_name2  TYPE string.
      CLEAR lv_parent_name2.
      IF lo_parent2 IS NOT INITIAL AND lo_parent2->get_type( ) = if_ixml_node=>co_node_element.
        DATA(lo_parent_el2) = CAST if_ixml_element( lo_parent2 ).
        lv_parent_name2 = lo_parent_el2->get_attribute( 'Name' ).
        IF lv_parent_name2 IS INITIAL.
          lv_parent_name2 = lo_parent_el2->get_attribute( 'Namespace' ).
        ENDIF.
      ENDIF.

      DATA(lv_unique_key) = COND string(
        WHEN lv_parent_name2 IS NOT INITIAL
        THEN lv_nname2 && `:` && lv_parent_name2 && `/` && lv_ename2
        ELSE lv_nname2 && `:` && lv_ename2 ).

      DATA(lt_attrs2)    = read_all_attributes( lo_el2 ).
      DATA(lv_attrs_str) = serialize_attrs( lt_attrs2 ).

      DATA lv_raw TYPE string.
      lv_raw = |<{ lv_nname2 }|.
      LOOP AT lt_attrs2 INTO DATA(ls_a).
        lv_raw = lv_raw && | { ls_a-name }="{ ls_a-value }"|.
      ENDLOOP.
      lv_raw = lv_raw && COND #(
        WHEN lo_node->get_first_child( ) IS INITIAL THEN `/>`
        ELSE `>` ).

      lv_line_num += 1.
      IF lv_parent_name2 <> lv_last_parent.
        lv_position = 0.
        lv_last_parent = lv_parent_name2.
      ENDIF.
      lv_position += 1.

      APPEND VALUE ty_xml_node(
        node_key  = lv_unique_key
        node_type = lv_nname2
        node_name = lv_ename2
        raw_line  = lv_raw
        line_num  = lv_line_num
        position  = lv_position
        attrs     = lv_attrs_str
      ) TO rt_nodes.

      lo_node = lo_iter->get_next( ).
    ENDWHILE.
  ENDMETHOD.


  METHOD diff_struct.

    " ── Pass 1: duyệt base → tìm changed/removed/moved ──────────
    LOOP AT it_base ASSIGNING FIELD-SYMBOL(<b>).

      READ TABLE it_compare
        WITH KEY name  = <b>-name
                 ntype = <b>-ntype
        INTO DATA(ls_cmp).

      IF sy-subrc = 0.

        " [FIX] Deserialize note → attrs để so sánh đúng
        DATA(lt_attrs_old) = parse_note_to_attrs( <b>-note ).
        DATA(lt_attrs_new) = parse_note_to_attrs( ls_cmp-note ).

        DATA(lt_attr_diffs)  = diff_attributes(
          it_old = lt_attrs_old
          it_new = lt_attrs_new ).

        DATA lv_status TYPE string.
        DATA lv_note   TYPE string.

        IF ls_cmp-note <> <b>-note.
          lv_status = 'changed'.
          lv_note   = |Was: [{ <b>-note }] Now: [{ ls_cmp-note }]|.
        ELSEIF ls_cmp-position <> <b>-position AND <b>-ntype <> 'EntityType'.
          lv_status = 'moved'.
          lv_note   = |Pos { <b>-position } → { ls_cmp-position }|.
        ELSE.
          lv_status = 'unchanged'.
          lv_note   = <b>-note.
        ENDIF.

        APPEND VALUE ty_struct_node(
          name       = <b>-name
          ntype      = <b>-ntype
          status     = lv_status
          indent     = <b>-indent
          note       = lv_note
          position   = ls_cmp-position
          attr_diffs = lt_attr_diffs
        ) TO rt_diff.

      ELSE.
        " Kiểm tra type_changed (cùng name, khác ntype)
        READ TABLE it_compare WITH KEY name = <b>-name INTO DATA(ls_type_chg).
        IF sy-subrc = 0 AND ls_type_chg-ntype <> <b>-ntype.
          APPEND VALUE ty_struct_node(
            name   = <b>-name
            ntype  = <b>-ntype
            status = 'type_changed'
            indent = <b>-indent
            note   = |{ <b>-ntype } → { ls_type_chg-ntype }|
          ) TO rt_diff.
        ELSE.
          APPEND VALUE ty_struct_node(
            name   = <b>-name
            ntype  = <b>-ntype
            status = 'removed'
            indent = <b>-indent
            note   = <b>-note
          ) TO rt_diff.
        ENDIF.
      ENDIF.
    ENDLOOP.

    " ── Pass 2: duyệt compare → tìm added ────────────────────────
    LOOP AT it_compare ASSIGNING FIELD-SYMBOL(<c>).
      READ TABLE it_base
        WITH KEY name  = <c>-name
                 ntype = <c>-ntype
        TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        " Bỏ qua nếu node này đã được ghi nhận là type_changed ở Pass 1
        READ TABLE rt_diff
          WITH KEY name   = <c>-name
                   status = 'type_changed'
          TRANSPORTING NO FIELDS.
        IF sy-subrc <> 0.
          READ TABLE rt_diff
            WITH KEY name  = <c>-name
                     ntype = <c>-ntype
            TRANSPORTING NO FIELDS.
          IF sy-subrc <> 0.
            APPEND VALUE ty_struct_node(
              name     = <c>-name
              ntype    = <c>-ntype
              status   = 'added'
              indent   = <c>-indent
              note     = <c>-note
              position = <c>-position
            ) TO rt_diff.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDLOOP.

    " ── Pass 3: detect rename ─────────────────────────────────────
    " removed + added cùng ntype + cùng note → renamed
    LOOP AT rt_diff ASSIGNING FIELD-SYMBOL(<rem>) WHERE status = 'removed'.
      LOOP AT rt_diff ASSIGNING FIELD-SYMBOL(<add>)
        WHERE status = 'added'
          AND ntype  = <rem>-ntype
          AND note   = <rem>-note.
        <rem>-status = 'renamed'.
        <rem>-note   = |{ <rem>-name } → { <add>-name } (same structure)|.
        <add>-status = 'renamed'.
        <add>-note   = |Renamed from { <rem>-name }|.
        EXIT.
      ENDLOOP.
    ENDLOOP.

    SORT rt_diff BY status ASCENDING ntype ASCENDING name ASCENDING.
  ENDMETHOD.


  METHOD diff_nodes.
    LOOP AT it_compare ASSIGNING FIELD-SYMBOL(<cn>).
      READ TABLE it_base WITH KEY node_key = <cn>-node_key INTO DATA(ls_base_node).
      IF sy-subrc = 0.
        IF ls_base_node-raw_line <> <cn>-raw_line.
          APPEND VALUE ty_xml_diff_line(
            line_num    = ls_base_node-line_num
            status      = 'removed'
            content     = ls_base_node-raw_line
            old_content = ls_base_node-raw_line
          ) TO rt_diff.
          APPEND VALUE ty_xml_diff_line(
            line_num    = <cn>-line_num
            status      = 'added'
            content     = <cn>-raw_line
            old_content = ls_base_node-raw_line
          ) TO rt_diff.
        ENDIF.
        IF ls_base_node-position <> <cn>-position.
          APPEND VALUE ty_xml_diff_line(
            line_num = <cn>-line_num
            status   = 'moved'
            content  = <cn>-raw_line
          ) TO rt_diff.
        ENDIF.
      ELSE.
        APPEND VALUE ty_xml_diff_line(
          line_num = <cn>-line_num
          status   = 'added'
          content  = <cn>-raw_line
        ) TO rt_diff.
      ENDIF.
    ENDLOOP.

    LOOP AT it_base ASSIGNING FIELD-SYMBOL(<bn>).
      READ TABLE it_compare WITH KEY node_key = <bn>-node_key TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        READ TABLE rt_diff
          WITH KEY status  = 'removed'
                   content = <bn>-raw_line
          TRANSPORTING NO FIELDS.
        IF sy-subrc <> 0.
          APPEND VALUE ty_xml_diff_line(
            line_num = <bn>-line_num
            status   = 'removed'
            content  = <bn>-raw_line
          ) TO rt_diff.
        ENDIF.
      ENDIF.
    ENDLOOP.

    SORT rt_diff BY line_num ASCENDING.
  ENDMETHOD.


  METHOD print.
    DATA lv_content  TYPE string.
    DATA lv_len      TYPE i.
    DATA lv_line_str TYPE string.

    WRITE: / '╔══════════════════════════════════════════════════════╗'.
    WRITE: / '║         METADATA COMPARE RESULT                     ║'.
    WRITE: / '╚══════════════════════════════════════════════════════╝'.
    WRITE: / '  OData Type     :', is_result-odata_version.
    WRITE: / '  Base version   :', is_result-base_version_id.
    WRITE: / '  Compare version:', is_result-compare_version_id.

    IF is_result-parse_error IS NOT INITIAL.
      WRITE: / '  !! PARSE ERROR :', is_result-parse_error.
      RETURN.
    ENDIF.

    WRITE: /.
    WRITE: / '┌─ Delta Summary ──────────────────────────────────────'.
    WRITE: / '│  [+] Added        :', is_result-added.
    WRITE: / '│  [-] Removed      :', is_result-removed.
    WRITE: / '│  [~] Changed      :', is_result-changed.
    WRITE: / '│  [>] Moved        :', is_result-moved.
    WRITE: / '│  [R] Renamed      :', is_result-renamed.
    WRITE: / '│  [T] Type changed :', is_result-type_changed.
    WRITE: / '│  [=] Unchanged    :', is_result-unchanged.
    WRITE: / '└──────────────────────────────────────────────────────'.
    WRITE: /.

    WRITE: / '┌─ Structural Diff ────────────────────────────────────'.
    WRITE: / '│  Icon  Name                             Type              Status'.
    LOOP AT is_result-struct_diff ASSIGNING FIELD-SYMBOL(<node>).
      IF iv_show_unchanged = abap_false AND <node>-status = 'unchanged'.
        CONTINUE.
      ENDIF.
      DATA(lv_ico) = get_icon( <node>-status ).
      DATA(lv_pad) = COND string( WHEN <node>-indent > 0 THEN '    +- ' ELSE '' ).
      WRITE: / '│ ', lv_ico, lv_pad && <node>-name, 48 <node>-ntype, 64 <node>-status.
      IF <node>-note IS NOT INITIAL AND <node>-status <> 'unchanged'.
        WRITE: / '│       >> ', <node>-note.
      ENDIF.
      LOOP AT <node>-attr_diffs INTO DATA(ls_ad).
        WRITE: / '│           attr [', ls_ad-attr_name, ']:',
                 ls_ad-old_value, '→', ls_ad-new_value.
      ENDLOOP.
    ENDLOOP.
    WRITE: / '└──────────────────────────────────────────────────────'.
    WRITE: /.

    WRITE: / '┌─ XML Node Diff ──────────────────────────────────────'.
    WRITE: / '│  Icon  Line    Status   Content'.
    LOOP AT is_result-xml_diff ASSIGNING FIELD-SYMBOL(<xl>).
      DATA(lv_xico) = get_icon( <xl>-status ).
      lv_content    = <xl>-content.
      lv_len        = strlen( lv_content ).
      IF lv_len > 160. lv_content = lv_content(160). ENDIF.
      " [FIX] Dùng string template để line_num không ghi đè cột status
      lv_line_str = |{ <xl>-line_num }|.
      WRITE: / '│ ', lv_xico, 'L:', lv_line_str, 20 <xl>-status, 30 lv_content.
      IF <xl>-old_content IS NOT INITIAL AND <xl>-status = 'added'.
        DATA lv_old TYPE string.
        lv_old = <xl>-old_content.
        lv_len = strlen( lv_old ).
        IF lv_len > 160. lv_old = lv_old(160). ENDIF.
        WRITE: / '│   was: ', lv_old.
      ENDIF.
    ENDLOOP.
    WRITE: / '└──────────────────────────────────────────────────────'.
    WRITE: /.
    WRITE: / '══ Compare completed ══════════════════════════════════'.
  ENDMETHOD.


  METHOD get_icon.
    rv_ico = SWITCH #( iv_status
      WHEN 'added'        THEN '[+]'
      WHEN 'removed'      THEN '[-]'
      WHEN 'changed'      THEN '[~]'
      WHEN 'moved'        THEN '[>]'
      WHEN 'renamed'      THEN '[R]'
      WHEN 'type_changed' THEN '[T]'
      ELSE                     '[=]' ).
  ENDMETHOD.

ENDCLASS.

