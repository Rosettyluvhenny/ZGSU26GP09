*&---------------------------------------------------------------------*
*& Report z_test_parser
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT z_test_parser.

DATA: lv_uuid_c32 TYPE sysuuid_c32 VALUE '8B95F36A4F271FD19DFE7989C734A5F6',
      lv_uuid_x16 TYPE sysuuid_x16,
      lv_gzip     TYPE zgp9_vrs_detail-metadata_xml.

*-----------------------------------------------------------------------
* Convert UUID C32 -> RAW16
*-----------------------------------------------------------------------
cl_system_uuid=>convert_uuid_c32_static(
  EXPORTING
    uuid     = lv_uuid_c32
  IMPORTING
    uuid_x16 = lv_uuid_x16 ).

*-----------------------------------------------------------------------
* Read metadata
*-----------------------------------------------------------------------
SELECT SINGLE metadata_xml
  FROM zgp9_vrs_detail
  WHERE detail_id = @lv_uuid_x16
  INTO @lv_gzip.

IF sy-subrc <> 0.
  WRITE: / 'Metadata not found.'.
  RETURN.
ENDIF.
*
**-----------------------------------------------------------------------
** Parse metadata
**-----------------------------------------------------------------------
*TRY.
*
*    DATA(lv_metadata_xml) =
*      zcl_gzip_helper=>gzip_to_xml(
*        iv_gzip = lv_gzip ).
*
*    DATA(ls_tree) =
*      zcl_test_parser_class=>parse(
*        iv_xml = lv_metadata_xml ).
*
*    DATA(lt_lines) =
*      zcl_test_parser_class=>print_tree(
*        ls_tree ).
*
*    LOOP AT lt_lines INTO DATA(lv_line).
*      WRITE: / lv_line.
*    ENDLOOP.
*
*  CATCH zcx_gsu26gp9 INTO DATA(lx).
*
*    WRITE: / lx->get_text( ).
*
*ENDTRY.
DATA(lv_xml) =
      zcl_gzip_helper=>gzip_to_xml(
        iv_gzip = lv_gzip ).
TRY.

    DATA(ls_tree) = zcl_test_parser=>parse(
      iv_xml = lv_xml ).

    WRITE: / 'OData Version:', ls_tree-odata_version.
    SKIP.

    LOOP AT ls_tree-nodes INTO DATA(ls_node).

      WRITE: / '========================================'.
      WRITE: / 'Node ID      :', ls_node-node_id.
      WRITE: / 'Parent ID    :', ls_node-parent_id.
      WRITE: / 'Semantic ID  :', ls_node-semantic_id.
      WRITE: / 'Path         :', ls_node-node_path.
      WRITE: / 'Type         :', ls_node-node_type.
      WRITE: / 'Name         :', ls_node-node_name.
      WRITE: / 'Alias        :', ls_node-node_alias.
      WRITE: / 'Depth        :', ls_node-depth.
      WRITE: / 'Seq          :', ls_node-seq.
      WRITE: / 'Start Offset :', ls_node-offset_start.
      WRITE: / 'End Offset   :', ls_node-offset_end.

      IF ls_node-attributes IS NOT INITIAL.
        WRITE: / 'Attributes:'.
        LOOP AT ls_node-attributes INTO DATA(ls_attr).
          WRITE: / '  ', ls_attr-name, '=', ls_attr-value.
        ENDLOOP.
      ENDIF.

      SKIP.

    ENDLOOP.

  CATCH zcx_gsu26gsp09 INTO DATA(lx).
    WRITE: / lx->get_text( ).
ENDTRY.
