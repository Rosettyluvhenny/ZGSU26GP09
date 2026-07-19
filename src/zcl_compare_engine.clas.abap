CLASS zcl_compare_engine DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    CONSTANTS:
      BEGIN OF gc_change_type,
        unchanged TYPE char10 VALUE 'UNCHANGED',
        changed   TYPE char10 VALUE 'CHANGED',
        added     TYPE char10 VALUE 'ADDED',
        deleted   TYPE char10 VALUE 'DELETED',
      END OF gc_change_type.

    TYPES:
      BEGIN OF ty_detail,
        detail_id      TYPE zgp9_vrs_detail-detail_id,
        service_def_id TYPE zgp9_vrs_detail-service_def_id,
        service_hash   TYPE zgp9_vrs_detail-service_hash,
      END OF ty_detail,
      tt_detail TYPE STANDARD TABLE OF ty_detail WITH EMPTY KEY.

    "! Compares detail records of two versions by service_hash
    "! @parameter iv_base_version | Base version GUID
    "! @parameter iv_comp_version | Compare version GUID
    "! @parameter rs_result       | Diff result (change / unchange / differ)
    CLASS-METHODS compare_versions
      IMPORTING
        iv_base_version  TYPE sysuuid_x16
        iv_comp_version  TYPE sysuuid_x16
      RETURNING
        VALUE(rs_result) TYPE zdvrsdiffresult.
*     Compare Nodes
    CLASS-METHODS compare_nodes
      IMPORTING
        it_old_nodes   TYPE zdnodetreett
        it_new_nodes   TYPE zdnodetreett
      RETURNING
        VALUE(rs_diff) TYPE zdnodediffresult.

* Compare Attributes
    CLASS-METHODS compare_attributes
      IMPORTING
        iv_semantic_id           TYPE string
        it_old_attributes        TYPE zdattributett
        it_new_attributes        TYPE zdattributett
      RETURNING
        VALUE(rt_attribute_diff) TYPE zdattributedifftt.

  PRIVATE SECTION.

    CLASS-METHODS select_details
      IMPORTING
        iv_version_id    TYPE sysuuid_x16
      RETURNING
        VALUE(rt_detail) TYPE tt_detail.

ENDCLASS.



CLASS zcl_compare_engine IMPLEMENTATION.
  METHOD compare_versions.

    DATA(lt_base)    = select_details( iv_base_version ).
    DATA(lt_compare) = select_details( iv_comp_version ).

    rs_result-baseversionid    = iv_base_version.
    rs_result-compareversionid = iv_comp_version.

    " --- base -> compare: unchanged / changed / deleted ---
    LOOP AT lt_base INTO DATA(ls_base).

      DATA(ls_cmp) = VALUE ty_detail(
        lt_compare[ service_def_id = ls_base-service_def_id ] OPTIONAL ).

      IF ls_cmp IS INITIAL.
        APPEND VALUE #( servicedefid    = ls_base-service_def_id
                         basedetailid    = ls_base-detail_id
                         comparedetailid = ''
                         changetype      = gc_change_type-deleted
        ) TO rs_result-differ.

      ELSE.
        IF ls_cmp-service_hash = ls_base-service_hash.
          APPEND VALUE #( servicedefid    = ls_base-service_def_id
                           basedetailid    = ls_base-detail_id
                           comparedetailid = ls_cmp-detail_id
                           changetype      = gc_change_type-unchanged
          ) TO rs_result-unchange.

        ELSE.
          APPEND VALUE #( servicedefid    = ls_base-service_def_id
                           basedetailid    = ls_base-detail_id
                           comparedetailid = ls_cmp-detail_id
                           changetype      = gc_change_type-changed
          ) TO rs_result-change.
        ENDIF.
      ENDIF.
    ENDLOOP.

    " --- compare -> base: added ---
    LOOP AT lt_compare INTO DATA(ls_compare).

      IF NOT line_exists( lt_base[ service_def_id = ls_compare-service_def_id ] ).
        APPEND VALUE #( servicedefid    = ls_compare-service_def_id
                         basedetailid    = ''
                         comparedetailid = ls_compare-detail_id
                         changetype      = gc_change_type-added
        ) TO rs_result-differ.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.


  METHOD select_details.

    SELECT detail_id, service_def_id, service_hash
      FROM zgp9_vrs_detail
      WHERE version_id = @iv_version_id
      INTO TABLE @rt_detail.

  ENDMETHOD.

  METHOD compare_nodes.

    " Build hash tables keyed by semantic_id
    DATA: lt_old_hash TYPE HASHED TABLE OF zdnodetree WITH UNIQUE KEY semantic_id,
          lt_new_hash TYPE HASHED TABLE OF zdnodetree WITH UNIQUE KEY semantic_id.

    lt_old_hash = it_old_nodes.
    lt_new_hash = it_new_nodes.

    " --- 1. ADDED nodes + MODIFIED nodes (drive from NEW side) ---
    LOOP AT it_new_nodes INTO DATA(ls_new_node).

      READ TABLE lt_old_hash INTO DATA(ls_old_node)
        WITH TABLE KEY semantic_id = ls_new_node-semantic_id.

      IF sy-subrc <> 0.
        " Not found in old -> node was added
        APPEND VALUE zdnodediff(
          semantic_id    = ls_new_node-semantic_id
          status        = 'ADDED'
          attributediff = VALUE #( )
        ) TO rs_diff-nodediff.

      ELSE.
        " Found in both -> delegate to attribute comparator
        DATA(lt_attr_diff) = compare_attributes(
          iv_semantic_id    = ls_new_node-semantic_id
          it_old_attributes = ls_old_node-attributes
          it_new_attributes = ls_new_node-attributes
        ).

        IF lt_attr_diff IS NOT INITIAL.
          " Any attribute added/changed/deleted -> node status = MODIFIED,
          " attribute diffs nested directly under this node
          APPEND VALUE zdnodediff(
            semantic_id    = ls_new_node-semantic_id
            status        = 'MODIFIED'
            attributediff = lt_attr_diff
          ) TO rs_diff-nodediff.
        ENDIF.
      ENDIF.

    ENDLOOP.

    " --- 2. DELETED nodes (drive from OLD side) ---
    LOOP AT it_old_nodes INTO DATA(ls_old_node2).

      READ TABLE lt_new_hash TRANSPORTING NO FIELDS
        WITH TABLE KEY semantic_id = ls_old_node2-semantic_id.

      IF sy-subrc <> 0.
        APPEND VALUE zdnodediff(
          semantic_id    = ls_old_node2-semantic_id
          status        = 'DELETED'
          attributediff = VALUE #( )
        ) TO rs_diff-nodediff.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD compare_attributes .

    DATA: lt_old_map TYPE HASHED TABLE OF zdattribute WITH UNIQUE KEY name,
          lt_new_map TYPE HASHED TABLE OF zdattribute WITH UNIQUE KEY name.

    lt_old_map = it_old_attributes.
    lt_new_map = it_new_attributes.

    " --- Added / Modified (drive from NEW side) ---
    LOOP AT it_new_attributes INTO DATA(ls_new_attr).

      READ TABLE lt_old_map INTO DATA(ls_old_attr)
        WITH TABLE KEY name = ls_new_attr-name.

      IF sy-subrc <> 0.
        APPEND VALUE zdattributediff(
          semantic_id = iv_semantic_id
          name       = ls_new_attr-name
          status     = 'ADDED'
          old_value   = ''
          new_value   = ls_new_attr-value
        ) TO rt_attribute_diff.

      ELSEIF ls_old_attr-value <> ls_new_attr-value.
        APPEND VALUE zdattributediff(
          semantic_id = iv_semantic_id
          name       = ls_new_attr-name
          status     = 'MODIFIED'
          old_value   = ls_old_attr-value
          new_value   = ls_new_attr-value
        ) TO rt_attribute_diff.
      ENDIF.

    ENDLOOP.

    " --- Deleted (drive from OLD side) ---
    LOOP AT it_old_attributes INTO DATA(ls_old_attr2).

      READ TABLE lt_new_map TRANSPORTING NO FIELDS
        WITH TABLE KEY name = ls_old_attr2-name.

      IF sy-subrc <> 0.
        APPEND VALUE zdattributediff(
          semantic_id = iv_semantic_id
          name       = ls_old_attr2-name
          status     = 'DELETED'
          old_value   = ls_old_attr2-value
          new_value   = ''
        ) TO rt_attribute_diff.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.
ENDCLASS.
