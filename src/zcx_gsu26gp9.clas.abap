CLASS zcx_gsu26gp9 DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES if_t100_message.

    DATA mv_group_id   TYPE ZGP9_GRP_ID_DE READ-ONLY.
    DATA mv_group_name TYPE ZGP9_GRP_NAME_DE READ-ONLY.
    DATA mv_odata_type TYPE string READ-ONLY.
    DATA mv_field      TYPE string READ-ONLY.
    DATA mv_version_id TYPE string READ-ONLY.
    DATA mv_detail     TYPE string READ-ONLY.
    DATA mv_var1       TYPE string READ-ONLY.
    DATA mv_var2       TYPE string READ-ONLY.

    CONSTANTS:
      BEGIN OF no_permission,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '001',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF no_permission,

      BEGIN OF invalid_input,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '002',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF invalid_input,

      BEGIN OF service_not_active,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '101',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF service_not_active,

      BEGIN OF service_not_found,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '102',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF service_not_found,

      BEGIN OF identical_hash,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '103',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF identical_hash,

      BEGIN OF insert_version_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '105',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF insert_version_failed,

      BEGIN OF update_registry_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '106',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF update_registry_failed,

      BEGIN OF hash_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '107',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF hash_failed,

      BEGIN OF unpublished_service,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '108',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF unpublished_service,

      BEGIN OF invalid_stat_trans,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '109',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF invalid_stat_trans,

      BEGIN OF build_client_fail,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '110',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF build_client_fail,

      BEGIN OF meta_fetch_v2_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '201',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF meta_fetch_v2_failed,

      BEGIN OF meta_fetch_v4_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '202',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF meta_fetch_v4_failed,

      BEGIN OF base64_encode_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '301',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF base64_encode_failed,

      BEGIN OF base64_decode_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '302',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF base64_decode_failed,

      BEGIN OF gzip_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '303',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF gzip_failed,

      BEGIN OF audit_log_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '401',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF audit_log_failed,

      BEGIN OF version_not_found,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '501',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF version_not_found,

      BEGIN OF compare_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '502',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF compare_failed,

      BEGIN OF node_parse_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '503',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF node_parse_failed,

      BEGIN OF nr_exhausted,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '601',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF nr_exhausted,

      BEGIN OF scheduler_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '701',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF scheduler_failed,
      BEGIN OF version_no_required,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '111',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF version_no_required,

      BEGIN OF unsupported_service_type,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '112',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF unsupported_service_type,

      BEGIN OF non_active_dupe_v2,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '113',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF non_active_dupe_v2,

      BEGIN OF non_active_dupe_v4,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '114',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF non_active_dupe_v4,

      BEGIN OF not_found_v2,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '115',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF not_found_v2,

      BEGIN OF not_found_v4,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '116',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF not_found_v4,
      BEGIN OF mail_config_missing,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '801',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF mail_config_missing,

      BEGIN OF mail_no_valid_recipient,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '802',
        attr1 TYPE scx_attrname VALUE '',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF mail_no_valid_recipient,

      BEGIN OF mail_all_recipient_invalid,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '803',
        attr1 TYPE scx_attrname VALUE '',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF mail_all_recipient_invalid,

      BEGIN OF mail_http_client_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '804',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF mail_http_client_failed,

      BEGIN OF mail_send_request_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '805',
        attr1 TYPE scx_attrname VALUE '',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF mail_send_request_failed,

      BEGIN OF mail_sendgrid_api_error,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '806',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE 'MV_VAR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF mail_sendgrid_api_error,

      BEGIN OF mail_bcs_failed,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '807',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF mail_bcs_failed,

      BEGIN OF mail_http_comm_error,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '808',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF mail_http_comm_error,
      BEGIN OF base_detail_not_found,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '117',
        attr1 TYPE scx_attrname VALUE '',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF base_detail_not_found,

      BEGIN OF compare_detail_not_found,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '118',
        attr1 TYPE scx_attrname VALUE 'MV_VAR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF compare_detail_not_found,

      BEGIN OF group_service_mismatch,
        msgid TYPE symsgid VALUE 'ZMG_GSU26GSP09',
        msgno TYPE symsgno VALUE '119',
        attr1 TYPE scx_attrname VALUE '',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF group_service_mismatch.

METHODS constructor
      IMPORTING
        iv_group_id   TYPE ZGP9_GRP_ID_DE OPTIONAL
        iv_group_name TYPE ZGP9_GRP_NAME_DE OPTIONAL
        iv_detail_id  TYPE zgp9_dtl_id_de OPTIONAL
        iv_odata_type TYPE string OPTIONAL
        iv_field      TYPE string OPTIONAL
        iv_version_id TYPE string OPTIONAL
        iv_version_no TYPE numc4 OPTIONAL
        iv_detail     TYPE string OPTIONAL
        iv_var1       TYPE string OPTIONAL
        iv_var2       TYPE string OPTIONAL
        textid        LIKE if_t100_message=>t100key OPTIONAL.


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
      CLASS-METHODS raise_mail_config_missing
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_mail_no_valid_recipient
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_mail_all_recip_invalid
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_mail_http_client_failed
      IMPORTING iv_subrc TYPE sy-subrc
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_mail_send_req_failed
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_mail_sendgrid_api_error
      IMPORTING iv_status_code TYPE i
                iv_body        TYPE string
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_mail_bcs_failed
      IMPORTING iv_reason TYPE string
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_mail_http_comm_error
      IMPORTING iv_reason TYPE string
      RAISING   zcx_gsu26gp9.
    CLASS-METHODS raise_build_client_fail
      IMPORTING
        iv_group_name TYPE zgp9_grp_name_de
        iv_detail     TYPE string
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_version_no_required
      IMPORTING iv_group_id TYPE ZGP9_GRP_ID_DE
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_unsupported_type
      IMPORTING iv_type TYPE string
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_non_active_dupe_v2
      IMPORTING
        iv_group_id   TYPE ZGP9_GRP_ID_DE
        iv_version_no TYPE numc4
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_non_active_dupe_v4
      IMPORTING iv_group_id TYPE ZGP9_GRP_ID_DE
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS raise_not_found_v2
      IMPORTING
        iv_group_id   TYPE ZGP9_GRP_ID_DE
        iv_version_no TYPE numc4
      RAISING zcx_gsu26gp9.

    CLASS-METHODS raise_not_found_v4
      IMPORTING iv_group_id TYPE ZGP9_GRP_ID_DE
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
    mv_var1       = iv_var1.
    mv_var2       = iv_var2.

    IF textid IS INITIAL.
      if_t100_message~t100key = if_t100_message=>default_textid.
    ELSE.
      if_t100_message~t100key = textid.
    ENDIF.
  ENDMETHOD.

  METHOD get_text.
    IF if_t100_message~t100key IS NOT INITIAL AND
       if_t100_message~t100key-msgid IS NOT INITIAL.
      result = super->get_text( ).
    ELSE.
      result = mv_detail.
    ENDIF.
  ENDMETHOD.

  METHOD raise_no_permission.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid  = no_permission
        iv_var1 = CONV string( sy-uname ).
  ENDMETHOD.

  METHOD raise_invalid_input.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid   = invalid_input
        iv_field = iv_field
        iv_var1  = iv_field.
  ENDMETHOD.

  METHOD raise_service_not_active.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid      = service_not_active
        iv_group_id = iv_group_id
        iv_var1     = CONV string( iv_group_id ).
  ENDMETHOD.

  METHOD raise_service_not_found.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid        = service_not_found
        iv_group_name = iv_group_name
        iv_odata_type = iv_odata_type
        iv_var1       = CONV string( iv_group_name )
        iv_var2       = iv_odata_type.
  ENDMETHOD.

  METHOD raise_insert_version_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid        = insert_version_failed
        iv_version_id = iv_version_id
        iv_var1       = iv_version_id.
  ENDMETHOD.

  METHOD raise_update_registry_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid      = update_registry_failed
        iv_group_id = iv_group_id
        iv_var1     = CONV string( iv_group_id ).
  ENDMETHOD.

  METHOD raise_meta_fetch_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid        = COND #( WHEN iv_odata_type = 'V4'
                                 THEN meta_fetch_v4_failed
                                 ELSE meta_fetch_v2_failed )
        iv_group_name = iv_group_name
        iv_odata_type = iv_odata_type
        iv_var1       = CONV string( iv_group_name )
        iv_var2       = iv_detail.
  ENDMETHOD.

  METHOD raise_base64_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid  = COND #( WHEN iv_direction = 'decode'
                           THEN base64_decode_failed
                           ELSE base64_encode_failed )
        iv_var1 = iv_context.
  ENDMETHOD.

  METHOD raise_gzip_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid  = gzip_failed
        iv_var1 = iv_direction
        iv_var2 = iv_context.
  ENDMETHOD.

  METHOD raise_audit_log_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid      = audit_log_failed
        iv_group_id = iv_group_id
        iv_var1     = CONV string( iv_group_id ).
  ENDMETHOD.

  METHOD raise_version_not_found.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid        = version_not_found
        iv_version_id = iv_version_id
        iv_var1       = iv_version_id.
  ENDMETHOD.

  METHOD raise_compare_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid  = compare_failed
        iv_var1 = iv_base_version
        iv_var2 = iv_compare_version.
  ENDMETHOD.

  METHOD raise_nr_exhausted.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid  = nr_exhausted
        iv_var1 = iv_nr_object.
  ENDMETHOD.

  METHOD raise_scheduler_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid      = scheduler_failed
        iv_group_id = iv_group_id
        iv_var1     = CONV string( iv_group_id )
        iv_var2     = iv_reason.
  ENDMETHOD.

  METHOD raise_identical_hash.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid      = identical_hash
        iv_group_id = iv_group_id
        iv_var1     = CONV string( iv_group_id ).
  ENDMETHOD.

METHOD raise_hash_failed.
  RAISE EXCEPTION TYPE zcx_gsu26gp9
    EXPORTING
      textid        = hash_failed
      iv_group_name = CONV #( iv_group_name )
      iv_var1       = CONV string( iv_group_name ).
ENDMETHOD.

  METHOD raise_unpublished_service.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid        = unpublished_service
        iv_group_name = iv_group_name
        iv_version_no = iv_version_no
        iv_var1       = CONV string( iv_group_name )
        iv_var2       = |{ iv_version_no }|.
  ENDMETHOD.

  METHOD raise_invalid_stat_trans.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid      = invalid_stat_trans
        iv_group_id = iv_group_id
        iv_var1     = CONV string( iv_group_id )
        iv_var2     = iv_detail.
  ENDMETHOD.

  METHOD raise_node_parse_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid       = node_parse_failed
        iv_detail_id = iv_detail_id
        iv_var1      = CONV string( iv_detail_id )
        iv_var2      = iv_detail.
  ENDMETHOD.

  METHOD raise_build_client_fail.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid        = build_client_fail
        iv_group_name = iv_group_name
        iv_var1       = CONV string( iv_group_name )
        iv_var2       = iv_detail.
  ENDMETHOD.


  METHOD raise_version_no_required.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid      = version_no_required
        iv_group_id = iv_group_id
        iv_var1     = CONV string( iv_group_id ).
  ENDMETHOD.

  METHOD raise_unsupported_type.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid  = unsupported_service_type
        iv_var1 = iv_type.
  ENDMETHOD.

  METHOD raise_non_active_dupe_v2.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid      = non_active_dupe_v2
        iv_group_id = iv_group_id
        iv_var1     = CONV string( iv_group_id )
        iv_var2     = |{ iv_version_no }|.
  ENDMETHOD.

  METHOD raise_non_active_dupe_v4.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid      = non_active_dupe_v4
        iv_group_id = iv_group_id
        iv_var1     = CONV string( iv_group_id ).
  ENDMETHOD.

  METHOD raise_not_found_v2.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid      = not_found_v2
        iv_group_id = iv_group_id
        iv_var1     = CONV string( iv_group_id )
        iv_var2     = |{ iv_version_no }|.
  ENDMETHOD.

  METHOD raise_not_found_v4.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid      = not_found_v4
        iv_group_id = iv_group_id
        iv_var1     = CONV string( iv_group_id ).
  ENDMETHOD.


  METHOD raise_mail_config_missing.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid = mail_config_missing.
  ENDMETHOD.

  METHOD raise_mail_no_valid_recipient.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid = mail_no_valid_recipient.
  ENDMETHOD.

  METHOD raise_mail_all_recip_invalid.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid = mail_all_recipient_invalid.
  ENDMETHOD.

  METHOD raise_mail_http_client_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid  = mail_http_client_failed
        iv_var1 = |{ iv_subrc }|.
  ENDMETHOD.

  METHOD raise_mail_send_req_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid = mail_send_request_failed.
  ENDMETHOD.

  METHOD raise_mail_sendgrid_api_error.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid  = mail_sendgrid_api_error
        iv_var1 = |{ iv_status_code }|
        iv_var2 = iv_body.
  ENDMETHOD.

  METHOD raise_mail_bcs_failed.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid  = mail_bcs_failed
        iv_var1 = iv_reason.
  ENDMETHOD.

  METHOD raise_mail_http_comm_error.
    RAISE EXCEPTION TYPE zcx_gsu26gp9
      EXPORTING
        textid  = mail_http_comm_error
        iv_var1 = iv_reason.
  ENDMETHOD.

ENDCLASS.
