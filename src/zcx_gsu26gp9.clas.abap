CLASS zcx_gsu26gp9 DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    DATA mv_group_id   TYPE ZGP9_GRP_ID_DE READ-ONLY.
    DATA mv_group_name TYPE ZGP9_GRP_NAME_DE READ-ONLY.
    DATA mv_odata_type TYPE string READ-ONLY.
    DATA mv_field      TYPE string READ-ONLY.
    DATA mv_version_id TYPE string READ-ONLY.
    DATA mv_detail     TYPE string READ-ONLY.

    METHODS constructor
      IMPORTING
        iv_group_id   TYPE ZGP9_GRP_ID_DE OPTIONAL
        iv_group_name TYPE ZGP9_GRP_NAME_DE OPTIONAL
        iv_detail_id     TYPE zgp9_dtl_id_de  OPTIONAL
        iv_odata_type TYPE string OPTIONAL
        iv_field      TYPE string OPTIONAL
        iv_version_id TYPE string OPTIONAL
        iv_version_no TYPE numc4 OPTIONAL
        iv_detail     TYPE string OPTIONAL.


    CLASS-METHODS raise_hash_failed
      IMPORTING iv_group_name TYPE ZGP9_GRP_ID_DE
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_no_permission
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_invalid_input
      IMPORTING iv_field TYPE string
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_service_not_active
      IMPORTING iv_group_id TYPE ZGP9_GRP_ID_DE
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_service_not_found
      IMPORTING
        iv_group_name TYPE ZGP9_GRP_NAME_DE
        iv_odata_type TYPE string
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_insert_version_failed
      IMPORTING iv_version_id TYPE string
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_update_registry_failed
      IMPORTING iv_group_id TYPE ZGP9_GRP_ID_DE
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_meta_fetch_failed
      IMPORTING
        iv_group_name TYPE ZGP9_GRP_NAME_DE
        iv_odata_type TYPE string
        iv_detail     TYPE string
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_base64_failed
      IMPORTING
        iv_direction TYPE string
        iv_context   TYPE string
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_gzip_failed
      IMPORTING
        iv_direction TYPE string
        iv_context   TYPE string
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_audit_log_failed
      IMPORTING iv_group_id TYPE ZGP9_GRP_ID_DE
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_version_not_found
      IMPORTING iv_version_id TYPE string
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_compare_failed
      IMPORTING
        iv_base_version    TYPE string
        iv_compare_version TYPE string
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_nr_exhausted
      IMPORTING iv_nr_object TYPE string
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_scheduler_failed
      IMPORTING
        iv_group_id TYPE ZGP9_GRP_ID_DE
        iv_reason   TYPE string
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_identical_hash
      IMPORTING iv_group_id TYPE zgp9_grp_id_de
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_unpublished_service
      IMPORTING
        iv_group_name  TYPE ZGP9_GRP_NAME_DE
        iv_version_no TYPE numc4
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_invalid_stat_trans
      IMPORTING
        iv_group_id  TYPE ZGP9_GRP_ID_DE
        iv_detail   TYPE string
      RAISING   zcx_gsu26gp9.
    CLASS-METHODS raise_node_parse_failed
      IMPORTING
        iv_detail_id  TYPE zgp9_dtl_id_de
        iv_detail   TYPE string
      RAISING   zcx_gsu26gp9.
    METHODS get_text REDEFINITION.
ENDCLASS.

CLASS zcx_gsu26gp9 IMPLEMENTATION.

  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    super->constructor( ).
    mv_group_id   = iv_group_id.
    mv_group_name = iv_group_name.
    mv_odata_type = iv_odata_type.
    mv_field      = iv_field.
    mv_version_id = iv_version_id.
    mv_detail     = iv_detail.
  ENDMETHOD.

  METHOD raise_no_permission.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_detail = |User { sy-uname } is not authorized (no active role)|.
  ENDMETHOD.

  METHOD raise_invalid_input.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_field  = iv_field
        iv_detail = |Invalid input: { iv_field }|.
  ENDMETHOD.

  METHOD raise_service_not_active.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_group_id = iv_group_id
        iv_detail   = |Service { iv_group_id } is not ACTIVE|.
  ENDMETHOD.

  METHOD raise_service_not_found.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_group_name = iv_group_name
        iv_odata_type = iv_odata_type
        iv_detail     = |Service { iv_group_name } (type { iv_odata_type }) not found|.
  ENDMETHOD.

  METHOD raise_insert_version_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_version_id = iv_version_id
        iv_detail     = |Failed to insert version { iv_version_id }|.
  ENDMETHOD.

  METHOD raise_update_registry_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_detail = |Failed to update registry for service { iv_group_id } |.
  ENDMETHOD.

  METHOD raise_meta_fetch_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_group_name = iv_group_name
        iv_odata_type = iv_odata_type
        iv_detail     = iv_detail.
  ENDMETHOD.

  METHOD raise_base64_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_detail = |{ iv_direction } failed: { iv_context }|.
  ENDMETHOD.

  METHOD raise_audit_log_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_group_id = iv_group_id
        iv_detail   = |Failed to write audit log for { iv_group_id }|.
  ENDMETHOD.

  METHOD raise_version_not_found.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_version_id = iv_version_id
        iv_detail     = |Version { iv_version_id } not found|.
  ENDMETHOD.

  METHOD raise_compare_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_detail =
          |Comparison between version { iv_base_version } and { iv_compare_version } failed|.
  ENDMETHOD.

  METHOD raise_nr_exhausted.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_detail = |Number range { iv_nr_object } exhausted|.
  ENDMETHOD.

  METHOD raise_scheduler_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_group_id = iv_group_id
        iv_detail   = |Auto scheduler failed: { iv_reason }|.
  ENDMETHOD.

  METHOD raise_identical_hash.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_group_id = iv_group_id
        iv_detail   = |Identical hash detected for group { iv_group_id }, no new version created|.
  ENDMETHOD.

  METHOD get_text.
    result = mv_detail.
  ENDMETHOD.

  METHOD raise_hash_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_group_name = CONV #( iv_group_name )
        iv_detail     = |Hash generation failed for service { iv_group_name }|.
  ENDMETHOD.

  METHOD raise_unpublished_service.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_group_name = iv_group_name
        iv_version_no = iv_version_no
        iv_detail   = |Unpublished version exists for service { iv_group_name }|.

       ENDMETHOD.
  METHOD raise_invalid_stat_trans.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
        EXPORTING
         iv_group_id = iv_group_id
         iv_detail = iv_detail.
           ENDMETHOD.
  METHOD raise_gzip_failed.
       RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        iv_detail = |{ iv_direction } failed: { iv_context }|.
  ENDMETHOD.

  METHOD raise_node_parse_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
            EXPORTING
             iv_detail_id = iv_detail_id
             iv_detail = iv_detail.
  ENDMETHOD.

ENDCLASS.
