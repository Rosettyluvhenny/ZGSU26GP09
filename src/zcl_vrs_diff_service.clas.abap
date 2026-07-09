CLASS zcl_vrs_diff_service DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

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
    CLASS-METHODS compare
      IMPORTING
        iv_base_version    TYPE sysuuid_x16
        iv_comp_version    TYPE sysuuid_x16
      RETURNING
        VALUE(rs_result)   TYPE zdvrsdiffresult.

  PRIVATE SECTION.

    CLASS-METHODS select_details
      IMPORTING
        iv_version_id  TYPE sysuuid_x16
      RETURNING
        VALUE(rt_detail) TYPE tt_detail.

ENDCLASS.


CLASS zcl_vrs_diff_service IMPLEMENTATION.

  METHOD compare.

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

ENDCLASS.
