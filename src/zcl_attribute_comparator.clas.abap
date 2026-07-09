CLASS zcl_attribute_comparator DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS compare
      IMPORTING
        iv_semantic_id           TYPE string
        it_old_attributes        TYPE zdattributett
        it_new_attributes        TYPE zdattributett
      RETURNING
        VALUE(rt_attribute_diff) TYPE zdattributedifftt.

ENDCLASS.


CLASS zcl_attribute_comparator IMPLEMENTATION.

  METHOD compare.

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
