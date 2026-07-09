*&---------------------------------------------------------------------*
*& Report z_test_compare_version
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT z_test_compare_version.

PARAMETERS:
  p_base TYPE zgp9_vrs_detail-version_id OBLIGATORY,
  p_comp TYPE zgp9_vrs_detail-version_id OBLIGATORY.

*-----------------------------------------------------------------------
* Types
*-----------------------------------------------------------------------
TYPES:
  BEGIN OF ty_detail,
    detail_id      TYPE zgp9_vrs_detail-detail_id,
    service_def_id TYPE zgp9_vrs_detail-service_def_id,
    service_hash   TYPE zgp9_vrs_detail-service_hash,
  END OF ty_detail.

TYPES:
  BEGIN OF ty_result,
    service_def_id TYPE zgp9_vrs_detail-service_def_id,
    base_detail_id TYPE zgp9_vrs_detail-detail_id,
    comp_detail_id TYPE zgp9_vrs_detail-detail_id,
    change_type    TYPE string,
  END OF ty_result.

*-----------------------------------------------------------------------
* Data
*-----------------------------------------------------------------------
DATA:
  lt_base    TYPE STANDARD TABLE OF ty_detail,
  lt_compare TYPE STANDARD TABLE OF ty_detail,
  lt_result  TYPE STANDARD TABLE OF ty_result.

*-----------------------------------------------------------------------
* Start
*-----------------------------------------------------------------------
START-OF-SELECTION.

  SELECT detail_id,
         service_def_id,
         service_hash
    FROM zgp9_vrs_detail
    WHERE version_id = @p_base
    INTO TABLE @lt_base.

  SELECT detail_id,
         service_def_id,
         service_hash
    FROM zgp9_vrs_detail
    WHERE version_id = @p_comp
    INTO TABLE @lt_compare.

*-----------------------------------------------------------------------
* Base -> Compare
*-----------------------------------------------------------------------
  LOOP AT lt_base INTO DATA(ls_base).

    DATA(ls_cmp) = VALUE ty_detail(
      lt_compare[
        service_def_id = ls_base-service_def_id
      ] OPTIONAL ).

    IF ls_cmp IS INITIAL.

      APPEND VALUE ty_result(
        service_def_id = ls_base-service_def_id
        base_detail_id = ls_base-detail_id
        comp_detail_id = ''
        change_type    = 'DELETED'
      ) TO lt_result.

    ELSEIF ls_cmp-service_hash = ls_base-service_hash.

      APPEND VALUE ty_result(
        service_def_id = ls_base-service_def_id
        base_detail_id = ls_base-detail_id
        comp_detail_id = ls_cmp-detail_id
        change_type    = 'UNCHANGED'
      ) TO lt_result.

    ELSE.

      APPEND VALUE ty_result(
        service_def_id = ls_base-service_def_id
        base_detail_id = ls_base-detail_id
        comp_detail_id = ls_cmp-detail_id
        change_type    = 'CHANGED'
      ) TO lt_result.

    ENDIF.

  ENDLOOP.

*-----------------------------------------------------------------------
* Added
*-----------------------------------------------------------------------
  LOOP AT lt_compare INTO DATA(ls_compare).

    IF NOT line_exists(
      lt_base[
        service_def_id = ls_compare-service_def_id
      ] ).

      APPEND VALUE ty_result(
        service_def_id = ls_compare-service_def_id
        base_detail_id = ''
        comp_detail_id = ls_compare-detail_id
        change_type    = 'ADDED'
      ) TO lt_result.

    ENDIF.

  ENDLOOP.

*-----------------------------------------------------------------------
* Output
*-----------------------------------------------------------------------
  ULINE.
  WRITE: / 'Base Version    :', p_base.
  WRITE: / 'Compare Version :', p_comp.
  ULINE.

  FORMAT COLOR COL_HEADING.
  WRITE: / 'Service Def',
           35 'Base Detail',
           70 'Compare Detail',
           105 'Status'.
  FORMAT RESET.

  LOOP AT lt_result INTO DATA(ls_result).

    WRITE: /
      ls_result-service_def_id,
      35 ls_result-base_detail_id,
      70 ls_result-comp_detail_id,
      105 ls_result-change_type.

  ENDLOOP.
