CLASS ltcl_node_parser DEFINITION DEFERRED.
CLASS zcl_node_parser DEFINITION LOCAL FRIENDS ltcl_node_parser.

CLASS ltcl_node_parser DEFINITION FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.

    " ── Nhóm A: parse() - test tích hợp toàn bộ pipeline ─────────
    " parse() khai báo RAISING zcx_gsu26gp9 (checked exception) nên các
    " test không bọc TRY/CATCH (happy path) phải khai báo RAISING lại -
    " ABAP Unit coi exception chưa bắt được là test fail, không cần catch
    " thủ công.
    METHODS parse_self_closing_root    FOR TESTING RAISING zcx_gsu26gp9.
    METHODS parse_root_with_name_attr  FOR TESTING RAISING zcx_gsu26gp9.
    METHODS parse_nested_semantic_id   FOR TESTING RAISING zcx_gsu26gp9.
    METHODS parse_duplicate_name_dedup FOR TESTING RAISING zcx_gsu26gp9.
    METHODS parse_ordinal_fallback     FOR TESTING RAISING zcx_gsu26gp9.
    METHODS parse_comment_cdata_safe   FOR TESTING RAISING zcx_gsu26gp9.
    METHODS parse_invalid_xml_raises   FOR TESTING.
    METHODS parse_empty_string_raises  FOR TESTING.

    " ── Nhóm B: filter_by / find_by_semantic_id / get_attr_value ─
    " Dùng fixture dựng tay, không gọi parse() thật để test độc lập
    " với logic parse XML.
    METHODS fixture_tree RETURNING VALUE(rs_tree) TYPE zcl_node_parser=>ty_tree.

    METHODS filter_by_name_match       FOR TESTING.
    METHODS filter_by_node_type_match  FOR TESTING.
    METHODS filter_by_alias_match      FOR TESTING.
    METHODS filter_by_no_criteria_all  FOR TESTING.
    METHODS find_by_semantic_id_found  FOR TESTING.
    METHODS find_by_semantic_id_miss   FOR TESTING.
    METHODS get_attr_value_found       FOR TESTING.
    METHODS get_attr_value_not_found   FOR TESTING.

    " ── Nhóm C: find_tag_end (private, thuần string) ─────────────
    METHODS tag_end_simple_no_quotes   FOR TESTING.
    METHODS tag_end_skips_dquote_gt    FOR TESTING.
    METHODS tag_end_skips_squote_gt    FOR TESTING.
    METHODS tag_end_missing_returns_m1 FOR TESTING.

ENDCLASS.


CLASS ltcl_node_parser IMPLEMENTATION.

*----------------------------------------------------------------*
* Nhóm A - parse()
*----------------------------------------------------------------*

  METHOD parse_self_closing_root.
    " Trường hợp đơn giản nhất: 1 root tự đóng, không attribute, không con.
    " Kiểm tra: đúng 1 node, root_ids có 1 phần tử, node_type đúng, depth=0,
    " và offset_start/offset_end bao trọn đúng tag "<Root/>".
    DATA(lv_xml) = `<Root/>`.

    DATA(ls_tree) = zcl_node_parser=>parse(
      iv_xml       = lv_xml
      iv_detail_id = '0001' ).

    cl_abap_unit_assert=>assert_equals( act = lines( ls_tree-nodes ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lines( ls_tree-root_ids ) exp = 1 ).

    DATA(ls_root) = ls_tree-nodes[ 1 ].
    cl_abap_unit_assert=>assert_equals( act = ls_root-node_type exp = 'Root' ).
    cl_abap_unit_assert=>assert_equals( act = ls_root-depth exp = 0 ).

    " Snippet lấy lại từ chính iv_xml theo offset phải khớp nguyên văn tag gốc
    DATA(lv_len) = ls_root-offset_end - ls_root-offset_start + 1.
    DATA(lv_snippet) = lv_xml+ls_root-offset_start(lv_len).
    cl_abap_unit_assert=>assert_equals( act = lv_snippet exp = `<Root/>` ).
  ENDMETHOD.

  METHOD parse_root_with_name_attr.
    " Root có attribute Name -> semantic_id phải ưu tiên dùng Name, dạng
    " "/Tag[Name=value]" thay vì rơi vào nhánh đánh số thứ tự (#n).
    DATA(lv_xml) = `<EntityType Name="Product"></EntityType>`.

    DATA(ls_tree) = zcl_node_parser=>parse(
      iv_xml       = lv_xml
      iv_detail_id = '0002' ).

    DATA(ls_root) = ls_tree-nodes[ 1 ].
    cl_abap_unit_assert=>assert_equals(
      act = ls_root-semantic_id
      exp = '/EntityType[Name=Product]' ).

    " Tag không tự đóng: offset phải trải dài tới đúng '>' của thẻ đóng </EntityType>
    DATA(lv_len) = ls_root-offset_end - ls_root-offset_start + 1.
    DATA(lv_snippet) = lv_xml+ls_root-offset_start(lv_len).
    cl_abap_unit_assert=>assert_equals( act = lv_snippet exp = lv_xml ).
  ENDMETHOD.

  METHOD parse_nested_semantic_id.
    " Cây 3 cấp Schema > EntityType > Property. Kiểm tra:
    " - parent_id được nối đúng theo thứ tự tài liệu (document order)
    " - depth tăng dần theo từng cấp
    " - semantic_id là ĐƯỜNG DẪN TUYỆT ĐỐI từ root, không phải delta tương đối
    DATA(lv_xml) =
      `<Schema><EntityType Name="Product"><Property Name="ID"/></EntityType></Schema>`.

    DATA(ls_tree) = zcl_node_parser=>parse(
      iv_xml       = lv_xml
      iv_detail_id = '0003' ).

    cl_abap_unit_assert=>assert_equals( act = lines( ls_tree-nodes ) exp = 3 ).

    DATA(ls_schema) = ls_tree-nodes[ node_type = 'Schema' ].
    DATA(ls_entity)  = ls_tree-nodes[ node_type = 'EntityType' ].
    DATA(ls_prop)    = ls_tree-nodes[ node_type = 'Property' ].

    cl_abap_unit_assert=>assert_equals( act = ls_schema-depth exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = ls_entity-depth exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_prop-depth exp = 2 ).

    cl_abap_unit_assert=>assert_equals( act = ls_entity-parent_id exp = ls_schema-node_id ).
    cl_abap_unit_assert=>assert_equals( act = ls_prop-parent_id exp = ls_entity-node_id ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_prop-semantic_id
      exp = '/Schema(#1)/EntityType[Name=Product]/Property[Name=ID]' ).
  ENDMETHOD.

  METHOD parse_duplicate_name_dedup.
    " 2 EntityType cùng Name="Product" dưới cùng 1 parent -> route trùng nhau.
    " gt_used_routes phải phát hiện và gắn hậu tố "~2" cho node thứ 2, đảm bảo
    " semantic_id là duy nhất toàn cây (invariant quan trọng nhất của class này).
    DATA(lv_xml) =
      `<Schema><EntityType Name="Product"/><EntityType Name="Product"/></Schema>`.

    DATA(ls_tree) = zcl_node_parser=>parse(
      iv_xml       = lv_xml
      iv_detail_id = '0004' ).

    DATA(lt_entities) = VALUE zdnodetreett(
      FOR ls IN ls_tree-nodes WHERE ( node_type = 'EntityType' ) ( ls ) ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_entities ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals(
      act = lt_entities[ 1 ]-semantic_id
      exp = '/Schema(#1)/EntityType[Name=Product]' ).
    cl_abap_unit_assert=>assert_equals(
      act = lt_entities[ 2 ]-semantic_id
      exp = '/Schema(#1)/EntityType[Name=Product]~2' ).
  ENDMETHOD.

  METHOD parse_ordinal_fallback.
    " 3 phần tử con cùng tag nhưng KHÔNG có Name/Target/Alias -> phải rơi vào
    " nhánh đánh số thứ tự Tag(#1), Tag(#2), Tag(#3) theo đúng thứ tự tài liệu.
    DATA(lv_xml) = `<Schema><Comment/><Comment/><Comment/></Schema>`.

    DATA(ls_tree) = zcl_node_parser=>parse(
      iv_xml       = lv_xml
      iv_detail_id = '0005' ).

    DATA(lt_comments) = VALUE zdnodetreett(
      FOR ls IN ls_tree-nodes WHERE ( node_type = 'Comment' ) ( ls ) ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_comments[ 1 ]-semantic_id exp = '/Schema(#1)/Comment(#1)' ).
    cl_abap_unit_assert=>assert_equals(
      act = lt_comments[ 2 ]-semantic_id exp = '/Schema(#1)/Comment(#2)' ).
    cl_abap_unit_assert=>assert_equals(
      act = lt_comments[ 3 ]-semantic_id exp = '/Schema(#1)/Comment(#3)' ).
  ENDMETHOD.

  METHOD parse_comment_cdata_safe.
    " Regression test cho compute_offsets: XML comment chứa ký tự '>' bên
    " trong nội dung comment không được làm lệch việc dò offset của node
    " thật sự tiếp theo (Child). Nếu logic bỏ qua comment sai, node count
    " hoặc offset của Child sẽ sai lệch.
    DATA(lv_xml) = `<Root><!-- a > b comment --><Child/></Root>`.

    DATA(ls_tree) = zcl_node_parser=>parse(
      iv_xml       = lv_xml
      iv_detail_id = '0006' ).

    cl_abap_unit_assert=>assert_equals( act = lines( ls_tree-nodes ) exp = 2 ).

    DATA(ls_child) = ls_tree-nodes[ node_type = 'Child' ].
    DATA(lv_len)     = ls_child-offset_end - ls_child-offset_start + 1.
    DATA(lv_snippet) = lv_xml+ls_child-offset_start(lv_len).
    cl_abap_unit_assert=>assert_equals( act = lv_snippet exp = `<Child/>` ).
  ENDMETHOD.

  METHOD parse_invalid_xml_raises.
    " XML thiếu thẻ đóng -> trình phân tích của cl_ixml phải báo lỗi,
    " và parse() phải bọc lại thành zcx_gsu26gp9 (không được để lỗi kỹ thuật
    " của cl_ixml lọt ra ngoài nguyên dạng).
    TRY.
        zcl_node_parser=>parse(
          iv_xml       = `<Root><Unclosed></Root>`
          iv_detail_id = '0007' ).
        cl_abap_unit_assert=>fail( 'Expected zcx_gsu26gp9 not raised' ).
      CATCH zcx_gsu26gp9.
        " OK - đúng như mong đợi
    ENDTRY.
  ENDMETHOD.

  METHOD parse_empty_string_raises.
    " Chuỗi rỗng -> xml_to_xstring trả về xstring rỗng -> parse() phải raise
    " ngay ở bước convert, trước khi chạm tới trình phân tích XML.
    TRY.
        zcl_node_parser=>parse(
          iv_xml       = ``
          iv_detail_id = '0008' ).
        cl_abap_unit_assert=>fail( 'Expected zcx_gsu26gp9 not raised' ).
      CATCH zcx_gsu26gp9.
        " OK - đúng như mong đợi
    ENDTRY.
  ENDMETHOD.

*----------------------------------------------------------------*
* Nhóm B - filter_by / find_by_semantic_id / get_attr_value
*----------------------------------------------------------------*

  METHOD fixture_tree.
    " Cây mẫu dựng tay (không qua parse()) dùng chung cho các test ở Nhóm B,
    " để test logic filter/find độc lập với logic parse XML thật.
    rs_tree-nodes = VALUE #(
      ( node_id    = 'N1'
        node_type  = 'EntityType'
        node_name  = 'Product'
        semantic_id = '/EntityType[Name=Product]' )
      ( node_id    = 'N2'
        node_type  = 'Property'
        node_name  = 'ID'
        semantic_id = '/EntityType[Name=Product]/Property[Name=ID]' )
      ( node_id    = 'N3'
        node_type  = 'Property'
        node_name  = 'DisplayName'
        node_alias = 'Name'
        semantic_id = '/EntityType[Name=Product]/Property[Name=DisplayName]' ) ).
  ENDMETHOD.

  METHOD filter_by_name_match.
    DATA(lt_result) = zcl_node_parser=>filter_by(
      is_tree = fixture_tree( )
      iv_name = 'ID' ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_result ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_result[ 1 ]-node_id exp = 'N2' ).
  ENDMETHOD.

  METHOD filter_by_node_type_match.
    DATA(lt_result) = zcl_node_parser=>filter_by(
      is_tree      = fixture_tree( )
      iv_node_type = 'Property' ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_result ) exp = 2 ).
  ENDMETHOD.

  METHOD filter_by_alias_match.
    DATA(lt_result) = zcl_node_parser=>filter_by(
      is_tree  = fixture_tree( )
      iv_alias = 'Name' ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_result ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_result[ 1 ]-node_id exp = 'N3' ).
  ENDMETHOD.

  METHOD filter_by_no_criteria_all.
    " Không truyền tiêu chí nào (tất cả OPTIONAL để trống) -> phải trả về
    " TOÀN BỘ node, vì mỗi điều kiện IS NOT INITIAL đều false nên không có
    " CONTINUE nào được kích hoạt.
    DATA(lt_result) = zcl_node_parser=>filter_by( is_tree = fixture_tree( ) ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_result ) exp = 3 ).
  ENDMETHOD.

  METHOD find_by_semantic_id_found.
    DATA(ls_result) = zcl_node_parser=>find_by_semantic_id(
      is_tree        = fixture_tree( )
      iv_semantic_id = '/EntityType[Name=Product]/Property[Name=ID]' ).

    cl_abap_unit_assert=>assert_equals( act = ls_result-node_id exp = 'N2' ).
  ENDMETHOD.

  METHOD find_by_semantic_id_miss.
    " semantic_id không tồn tại trong cây -> READ TABLE không tìm thấy,
    " rs_node phải là cấu trúc rỗng (node_id initial), không phải dòng đầu tiên
    " của bảng theo mặc định.
    DATA(ls_result) = zcl_node_parser=>find_by_semantic_id(
      is_tree        = fixture_tree( )
      iv_semantic_id = '/NotExist' ).

    cl_abap_unit_assert=>assert_initial( ls_result-node_id ).
  ENDMETHOD.

  METHOD get_attr_value_found.
    DATA(ls_node) = VALUE zdnodetree(
      attributes = VALUE #( ( name = 'Name' value = 'Product' ) ) ).

    DATA(lv_result) = zcl_node_parser=>get_attr_value(
      is_node      = ls_node
      iv_attr_name = 'Name' ).

    cl_abap_unit_assert=>assert_equals( act = lv_result exp = 'Product' ).
  ENDMETHOD.

  METHOD get_attr_value_not_found.
    DATA(ls_node) = VALUE zdnodetree(
      attributes = VALUE #( ( name = 'Name' value = 'Product' ) ) ).

    DATA(lv_result) = zcl_node_parser=>get_attr_value(
      is_node      = ls_node
      iv_attr_name = 'Type' ).

    cl_abap_unit_assert=>assert_initial( lv_result ).
  ENDMETHOD.

*----------------------------------------------------------------*
* Nhóm C - find_tag_end (private)
*----------------------------------------------------------------*

  METHOD tag_end_simple_no_quotes.
    " Trường hợp cơ bản: không có attribute, chỉ cần tìm '>' đầu tiên.
    DATA(lv_xml) = `<Root>`.

    DATA(lv_pos) = zcl_node_parser=>find_tag_end(
      iv_xml  = lv_xml
      iv_from = 0 ).

    cl_abap_unit_assert=>assert_equals( act = lv_pos exp = strlen( lv_xml ) - 1 ).
  ENDMETHOD.

  METHOD tag_end_skips_dquote_gt.
    " Dấu '>' nằm BÊN TRONG giá trị attribute có dấu ngoặc kép phải được bỏ
    " qua; hàm chỉ được dừng ở dấu '>' thật sự kết thúc thẻ.
    DATA(lv_xml) = `<Tag attr="a>b">`.

    DATA(lv_pos) = zcl_node_parser=>find_tag_end(
      iv_xml  = lv_xml
      iv_from = 0 ).

    cl_abap_unit_assert=>assert_equals( act = lv_pos exp = strlen( lv_xml ) - 1 ).
  ENDMETHOD.

  METHOD tag_end_skips_squote_gt.
    " Tương tự nhưng attribute dùng nháy đơn thay vì nháy kép.
    DATA(lv_xml) = `<Tag attr='a>b'>`.

    DATA(lv_pos) = zcl_node_parser=>find_tag_end(
      iv_xml  = lv_xml
      iv_from = 0 ).

    cl_abap_unit_assert=>assert_equals( act = lv_pos exp = strlen( lv_xml ) - 1 ).
  ENDMETHOD.

  METHOD tag_end_missing_returns_m1.
    " Không có dấu '>' nào trong chuỗi -> phải trả về -1 để caller biết
    " dừng vòng lặp quét (EXIT), tránh vòng lặp vô hạn hoặc đọc tràn offset.
    DATA(lv_pos) = zcl_node_parser=>find_tag_end(
      iv_xml  = `<Tag attr="unterminated`
      iv_from = 0 ).

    cl_abap_unit_assert=>assert_equals( act = lv_pos exp = -1 ).
  ENDMETHOD.

ENDCLASS.
