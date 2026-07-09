CLASS zcl_node_tree_comparator DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS compare
      IMPORTING
        it_old_nodes   TYPE zdnodetreett
        it_new_nodes   TYPE zdnodetreett
      RETURNING
        VALUE(rs_diff) TYPE zdnodediffresult.

  PRIVATE SECTION.
    DATA mo_attribute_comparator TYPE REF TO zcl_attribute_comparator.

    METHODS get_attribute_comparator
      RETURNING VALUE(ro_comparator) TYPE REF TO zcl_attribute_comparator.

ENDCLASS.


CLASS zcl_node_tree_comparator IMPLEMENTATION.

  METHOD get_attribute_comparator.
    IF mo_attribute_comparator IS NOT BOUND.
      mo_attribute_comparator = NEW zcl_attribute_comparator( ).
    ENDIF.
    ro_comparator = mo_attribute_comparator.
  ENDMETHOD.

  METHOD compare.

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
        DATA(lt_attr_diff) = get_attribute_comparator( )->compare(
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

ENDCLASS.
