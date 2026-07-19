CLASS zcl_dtl_metadata_provider DEFINITION
  PUBLIC

  FINAL

  CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS constructor
      IMPORTING
        iv_srvb_name TYPE sxco_srvb_object_name DEFAULT 'ZSB_ODATA_REGISTRY_A4'.
    TYPES: BEGIN OF ty_metadata_v4,
             iv_service_name TYPE zgp9_vrs_detail-service_def_id,
             metadata_xml    TYPE string,
           END OF ty_metadata_v4,
           tty_metadata_v4 TYPE STANDARD TABLE OF ty_metadata_v4 WITH KEY iv_service_name.

    CLASS-METHODS fetch_metadata_xml_v2
      IMPORTING
        iv_service_name TYPE char36
        iv_version      TYPE numc4          DEFAULT 1
        iv_destination  TYPE rfcdest    DEFAULT 'Z_ODATA_2'
        iv_namespace    TYPE /iwfnd/med_mdl_namespace
      RETURNING
        VALUE(rv_xml)   TYPE string
      RAISING
        zcx_gsu26gp9.

    CLASS-METHODS calculate_hash
      IMPORTING
        iv_metadata    TYPE string
        iv_group_name  TYPE zgp9_grp_name_de
      RETURNING
        VALUE(rv_hash) TYPE char64
      RAISING
        zcx_gsu26gp9.
    CLASS-METHODS fetch_metadata_xml_v4
      IMPORTING
        iv_group_id  TYPE char36
      RETURNING
        VALUE(rv_v4) TYPE tty_metadata_v4
      RAISING
        zcx_gsu26gp9.
    CLASS-METHODS:
      get_bep_group_info
        IMPORTING iv_group_id       TYPE /iwfnd/v4_med_group_id
        EXPORTING ev_system_alias   TYPE /iwfnd/if_v4_routing_types=>ty_e_system_alias
                  et_bep_group_info TYPE /iwfnd/if_v4_publishing_types=>ty_t_bep_group_info
        RAISING
                  zcx_gsu26gp9,

      build_metadata_uri
        IMPORTING iv_group_id     TYPE /iwfnd/v4_med_group_id
                  iv_system_alias TYPE /iwfnd/if_v4_routing_types=>ty_e_system_alias
                  is_service      TYPE /iwfnd/if_v4_publishing_types=>ty_s_bep_service_info
        RETURNING VALUE(rv_uri)   TYPE string,

      fetch_xml_by_uri
        IMPORTING iv_group_id   TYPE /iwfnd/v4_med_group_id
                  iv_uri        TYPE string
        RETURNING VALUE(rv_xml) TYPE string
        RAISING zcx_gsu26gp9.
    METHODS run.

  PRIVATE SECTION.

    CLASS-METHODS build_metadata_path_v2
      IMPORTING
        iv_service_name TYPE char36
        iv_version      TYPE i
        iv_namespace     TYPE /iwfnd/med_mdl_namespace
      RETURNING
        VALUE(rv_path)  TYPE string
      RAISING
        /iwfnd/cx_med_mdl_access.

    CLASS-METHODS execute_http_get
      IMPORTING
                iv_path        TYPE string
                iv_destination TYPE rfcdest
      RETURNING
                VALUE(rv_xml)  TYPE string
      RAISING   zcx_gsu26gp9.




    TYPES BEGIN OF ty_s_service_detail.
    INCLUDE TYPE /iwfnd/if_v4_publishing_types=>ty_s_bep_service_info.
    TYPES   change_date  TYPE d.
    TYPES   change_time  TYPE t.
    TYPES   line_no      TYPE i.
    TYPES END OF ty_s_service_detail.
    TYPES:
      ty_t_service_detail TYPE STANDARD TABLE OF ty_s_service_detail WITH DEFAULT KEY.

    DATA mv_srvb_name         TYPE sxco_srvb_object_name.
    DATA mv_system_alias      TYPE /iwfnd/if_v4_routing_types=>ty_e_system_alias.
    DATA mv_group_id          TYPE /iwfnd/v4_med_group_id.
    DATA mo_routing_config    TYPE REF TO /iwfnd/cl_v4_routing_config.
    DATA mo_publishing_config TYPE REF TO /iwfnd/cl_v4_publishing_config.
    DATA mt_service_detail    TYPE ty_t_service_detail.
    DATA mo_client_proxy      TYPE REF TO /iwfnd/cl_sutil_client_proxy.

    METHODS get_host_url
      RETURNING VALUE(rv_base_url) TYPE string.

    METHODS resolve_system_alias
      RETURNING VALUE(rv_success) TYPE abap_bool.

    METHODS load_service_details
      RETURNING VALUE(rv_success) TYPE abap_bool.

    METHODS fetch_metadata_for_service
      IMPORTING
        is_detail TYPE ty_s_service_detail.

    METHODS build_request_uri
      IMPORTING
        is_detail     TYPE ty_s_service_detail
      RETURNING
        VALUE(rv_uri) TYPE string.

ENDCLASS.

CLASS zcl_dtl_metadata_provider IMPLEMENTATION.

  METHOD fetch_metadata_xml_v2.
    TRY.
        DATA(lv_path) = build_metadata_path_v2(
          iv_service_name = iv_service_name
          iv_version      = CONV #( iv_version )
          iv_namespace = iv_namespace ).

        CHECK lv_path IS NOT INITIAL.

        DATA(ls_result) = execute_http_get(
          iv_path        = lv_path
          iv_destination = iv_destination
           ).
        IF ls_result IS INITIAL.
          zcx_gsu26gp9=>raise_meta_fetch_failed(
            iv_group_name = iv_service_name
            iv_odata_type = 'V2'
            iv_detail     = 'Failed to fetch metadata.'
            ).
        ELSE.
          rv_xml = ls_result.
        ENDIF.

      CATCH /iwfnd/cx_med_mdl_access.
        zcx_gsu26gp9=>raise_meta_fetch_failed(
          iv_group_name = iv_service_name
          iv_odata_type = 'V2'
          iv_detail     = 'Failed to fetch metadata.'
        ).

    ENDTRY.
  ENDMETHOD.

  METHOD build_metadata_path_v2.

    DATA: lv_guid    TYPE icfparguid,
          lv_package TYPE /iwfnd/med_mdl_namespace,
          lv_url     TYPE string.

    lv_guid =  /iwfnd/cl_icf_access=>gcs_icf_node_ids-lib_10.
    /iwfnd/cl_med_utils=>get_meta_data_doc_url_local(
      EXPORTING
        iv_icf_root_node_guid        = lv_guid
        iv_external_service_doc_name = CONV #( iv_service_name )
        iv_namespace                 = iv_namespace
        iv_version                   = CONV #( iv_version )
      RECEIVING
        rv_metadata_url              = lv_url ).

    CHECK lv_url IS NOT INITIAL.

    " Strip query string
    SPLIT lv_url AT '?' INTO lv_url DATA(lv_dummy).

    " Append $metadata segment
    lv_url = lv_url && '$metadata'.

    " Extract path from /sap/ onwards
    rv_path = COND #(
      WHEN sy-subrc = 0
      THEN lv_url
      ELSE lv_url ).

  ENDMETHOD.

  METHOD execute_http_get.

    DATA: lo_client TYPE REF TO if_http_client,
          lv_code   TYPE i,
          lv_reason TYPE string.

    cl_http_client=>create_by_destination(
      EXPORTING
        destination              = iv_destination
      IMPORTING
        client                   = lo_client
      EXCEPTIONS
        argument_not_found       = 1
        destination_not_found    = 2
        destination_no_authority = 3
        plugin_not_active        = 4
        internal_error           = 5
        OTHERS                   = 6 ).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    lo_client->request->set_method(
      if_http_request=>co_request_method_get ).

    cl_http_utility=>set_request_uri(
      request = lo_client->request
      uri     = iv_path ).

    lo_client->send(
      EXCEPTIONS
        http_communication_failure = 1
        http_invalid_state         = 2
        OTHERS                     = 3 ).

    IF sy-subrc <> 0.
      lo_client->close( ).
      RETURN.
    ENDIF.

    lo_client->receive(
      EXCEPTIONS
        http_communication_failure = 1
        http_invalid_state         = 2
        http_processing_failed     = 3
        OTHERS                     = 4 ).

    IF sy-subrc <> 0.
      lo_client->close( ).
      RETURN.
    ENDIF.

    lo_client->response->get_status(
      IMPORTING
        code   = lv_code
        reason = lv_reason ).

    IF lv_code <> 200.
      lo_client->close( ).
      RETURN.
    ENDIF.

    rv_xml = lo_client->response->get_cdata( ).
    lo_client->close( ).

  ENDMETHOD.

  METHOD calculate_hash.
    DATA lv_hash_x TYPE xstring.
    TRY.
        cl_abap_message_digest=>calculate_hash_for_char(
          EXPORTING
            if_algorithm = 'SHA-256'
            if_data      = iv_metadata
          IMPORTING
            ef_hashxstring = lv_hash_x ).

        rv_hash = lv_hash_x.
      CATCH  cx_abap_message_digest.
        zcx_gsu26gp9=>raise_hash_failed( iv_group_name = CONV #( iv_group_name ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD constructor.
    mv_srvb_name = iv_srvb_name.
    mv_group_id  = iv_srvb_name.
    mo_publishing_config = /iwfnd/cl_v4_publishing_config=>get_instance( ).
    mo_routing_config    = /iwfnd/cl_v4_routing_config=>get_instance( ).
    mo_client_proxy      = /iwfnd/cl_sutil_client_proxy=>get_instance( ).
  ENDMETHOD.


  METHOD run.
    DATA(lv_base_url) = get_host_url( ).
    WRITE: / lv_base_url.

    IF resolve_system_alias( ) = abap_false. RETURN. ENDIF.
    IF load_service_details( )  = abap_false. RETURN. ENDIF.

    LOOP AT mt_service_detail INTO DATA(ls_detail).
      fetch_metadata_for_service( ls_detail ).
    ENDLOOP.
  ENDMETHOD.


  METHOD get_host_url.
    DATA: lv_host     TYPE string,
          lv_port     TYPE string,
          lv_protocol TYPE string.

    CALL FUNCTION 'TH_GET_VIRT_HOST_DATA'
      EXPORTING
        protocol = 2
        virt_idx = 0
      IMPORTING
        hostname = lv_host
        port     = lv_port
      EXCEPTIONS
        OTHERS   = 99.

    IF sy-subrc = 0.
      lv_protocol = 'https'.
    ENDIF.

    CONCATENATE lv_protocol '://' lv_host ':' lv_port
                '/sap/opu/odata4/sap/' mv_srvb_name
      INTO rv_base_url.
  ENDMETHOD.


  METHOD resolve_system_alias.
    rv_success = abap_false.
    TRY.
        DATA(lt_assignments) = mo_routing_config->get_group_assignments(
                                  iv_group_id = CONV #( mv_srvb_name ) ).
        mv_system_alias = lt_assignments[ 1 ]-system_alias.
        rv_success = abap_true.
      CATCH /iwfnd/cx_v4_routing INTO DATA(lx_routing).
        WRITE: / lx_routing->get_exception_text( ).
    ENDTRY.

    IF mv_system_alias IS INITIAL OR mv_group_id IS INITIAL.
      rv_success = abap_false.
    ENDIF.
  ENDMETHOD.


  METHOD load_service_details.
    rv_success = abap_false.

    DATA: lt_bep_group_info TYPE /iwfnd/if_v4_publishing_types=>ty_t_bep_group_info,
          lx_gateway        TYPE REF TO /iwfnd/cx_gateway.

    TRY.
        mo_publishing_config->get_bep_groups(
          EXPORTING
            iv_system_alias   = mv_system_alias
            iv_group_id       = CONV #( mv_srvb_name )
          IMPORTING
            et_bep_group_info = lt_bep_group_info
        ).
      CATCH /iwfnd/cx_gateway INTO lx_gateway.
        MESSAGE lx_gateway->get_text_of_root( ) TYPE 'I' DISPLAY LIKE 'E'.
        RETURN.
    ENDTRY.

    FIELD-SYMBOLS: <ls_bep_group_info>   TYPE /iwfnd/if_v4_publishing_types=>ty_s_bep_group_info,
                   <ls_bep_service_info> TYPE /iwfnd/if_v4_publishing_types=>ty_s_bep_service_info.

    READ TABLE lt_bep_group_info ASSIGNING <ls_bep_group_info> INDEX 1.
    IF sy-subrc <> 0. RETURN. ENDIF.

    DATA: ls_service_detail TYPE ty_s_service_detail,
          lv_line_no        TYPE i.

    CLEAR mt_service_detail.

    LOOP AT <ls_bep_group_info>-t_service_info ASSIGNING <ls_bep_service_info>.
      MOVE-CORRESPONDING <ls_bep_service_info> TO ls_service_detail.
      /iwfnd/cl_v4_config_utils=>convert_to_local_time(
        EXPORTING
          iv_timestamp  = ls_service_detail-changed_ts
        IMPORTING
          ev_local_date = ls_service_detail-change_date
          ev_local_time = ls_service_detail-change_time
      ).
      ls_service_detail-line_no = lv_line_no = lv_line_no + 1.
      APPEND ls_service_detail TO mt_service_detail.
    ENDLOOP.

    rv_success = abap_true.
  ENDMETHOD.


  METHOD build_request_uri.
    DATA: lv_group_id      TYPE /iwfnd/v4_med_group_id,
          lv_service_id    TYPE /iwfnd/v4_med_service_id,
          lv_repository_id TYPE /iwfnd/v4_med_repository_id.

    lv_group_id = mv_srvb_name.
    TRANSLATE lv_group_id TO LOWER CASE.
    IF lv_group_id(1) <> '/'.
      CONCATENATE '/sap/' lv_group_id INTO lv_group_id.
    ENDIF.

    lv_service_id = is_detail-service_id.
    TRANSLATE lv_service_id TO LOWER CASE.
    IF lv_service_id(1) <> '/'.
      CONCATENATE '/sap/' lv_service_id INTO lv_service_id.
    ENDIF.

    lv_repository_id = is_detail-repository_id.
    TRANSLATE lv_repository_id TO LOWER CASE.

    IF mv_system_alias IS INITIAL.
      CONCATENATE '/sap/opu/odata4' lv_group_id '/' lv_repository_id
                  lv_service_id '/' is_detail-service_version '/$metadata'
        INTO rv_uri.
    ELSE.
      CONCATENATE '/sap/opu/odata4' lv_group_id '/' lv_repository_id
                  lv_service_id '/' is_detail-service_version
                  ';o=' mv_system_alias '/$metadata'
        INTO rv_uri.
    ENDIF.
  ENDMETHOD.


  METHOD fetch_metadata_for_service.

    DATA: lv_status_code   TYPE i,
          lv_status_text   TYPE string,
          lv_content_type  TYPE string,
          lv_error_text    TYPE string,
          lv_response_body TYPE xstring,
          ls_header        TYPE /iwfnd/sutil_property,
          lt_headers       TYPE /iwfnd/sutil_property_t.

    DATA(lv_request_uri) = build_request_uri( is_detail ).

    ls_header-name  = if_http_header_fields_sap=>request_method.
    ls_header-value = 'GET'.
    APPEND ls_header TO lt_headers.

    ls_header-name  = if_http_header_fields_sap=>request_uri.
    ls_header-value = lv_request_uri.
    APPEND ls_header TO lt_headers.

    mo_client_proxy->web_request(
      EXPORTING
        it_request_header = lt_headers
      IMPORTING
        ev_status_code    = lv_status_code
        ev_status_text    = lv_status_text
        ev_content_type   = lv_content_type
        ev_response_body  = lv_response_body
        ev_error_text     = lv_error_text
    ).

    IF lv_response_body IS INITIAL.
      IF lv_error_text IS NOT INITIAL.
        MESSAGE lv_error_text TYPE 'I' DISPLAY LIKE 'E'.
        RETURN.
      ELSEIF lv_status_code <> 200.
        MESSAGE lv_status_text TYPE 'I' DISPLAY LIKE 'E'.
        RETURN.
      ENDIF.
    ENDIF.

    /iwfnd/cl_sutil_xml_helper=>xml_display_by_browser(
  EXPORTING
    iv_xdoc         = lv_response_body
    iv_content_type = lv_content_type
  IMPORTING
    ev_error_text   = lv_error_text
).
    IF lv_error_text IS NOT INITIAL.
      MESSAGE lv_error_text TYPE 'I' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
  ENDMETHOD.

  METHOD get_bep_group_info.

    CLEAR: ev_system_alias, et_bep_group_info.

    " --- Resolve system alias ---
    TRY.
        DATA(lt_assignments) = /iwfnd/cl_v4_routing_config=>get_instance(
                               )->get_group_assignments( iv_group_id = iv_group_id ).
        ev_system_alias = lt_assignments[ 1 ]-system_alias.
      CATCH /iwfnd/cx_v4_routing INTO DATA(lx_routing).
        zcx_gsu26gp9=>raise_meta_fetch_failed(
          iv_group_name = iv_group_id
          iv_odata_type = 'V4'
          iv_detail     = lx_routing->get_exception_text( ) ).
    ENDTRY.

    " --- Load service details ---
    TRY.
        /iwfnd/cl_v4_publishing_config=>get_instance( )->get_bep_groups(
          EXPORTING
            iv_system_alias   = ev_system_alias
            iv_group_id       = iv_group_id
          IMPORTING
            et_bep_group_info = et_bep_group_info ).
      CATCH /iwfnd/cx_gateway INTO DATA(lx_gateway).
        zcx_gsu26gp9=>raise_meta_fetch_failed(
          iv_group_name = iv_group_id
          iv_odata_type = 'V4'
          iv_detail     = lx_gateway->get_text_of_root( ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD build_metadata_uri.

    DATA: lv_group_id      TYPE /iwfnd/v4_med_group_id,
          lv_service_id    TYPE /iwfnd/v4_med_service_id,
          lv_repository_id TYPE /iwfnd/v4_med_repository_id.

    lv_group_id = iv_group_id.
    TRANSLATE lv_group_id TO LOWER CASE.
    IF lv_group_id(1) <> '/'.
      CONCATENATE '/sap/' lv_group_id INTO lv_group_id.
    ENDIF.

    lv_service_id = is_service-service_id.
    TRANSLATE lv_service_id TO LOWER CASE.
    IF lv_service_id(1) <> '/'.
      CONCATENATE '/sap/' lv_service_id INTO lv_service_id.
    ENDIF.

    lv_repository_id = is_service-repository_id.
    TRANSLATE lv_repository_id TO LOWER CASE.

    rv_uri = COND string(
      WHEN iv_system_alias IS INITIAL
      THEN |/sap/opu/odata4{ lv_group_id }/{ lv_repository_id }{ lv_service_id }/{ is_service-service_version }/$metadata|
      ELSE |/sap/opu/odata4{ lv_group_id }/{ lv_repository_id }{ lv_service_id }/{ is_service-service_version };o={ iv_system_alias }/$metadata| ).

  ENDMETHOD.
  METHOD fetch_xml_by_uri.

    DATA: lv_status_code   TYPE i,
          lv_status_text   TYPE string,
          lv_content_type  TYPE string,
          lv_error_text    TYPE string,
          lv_response_body TYPE xstring,
          ls_header        TYPE /iwfnd/sutil_property,
          lt_headers       TYPE /iwfnd/sutil_property_t.

    ls_header-name  = if_http_header_fields_sap=>request_method.
    ls_header-value = 'GET'.
    APPEND ls_header TO lt_headers.

    ls_header-name  = if_http_header_fields_sap=>request_uri.
    ls_header-value = iv_uri.
    APPEND ls_header TO lt_headers.

    DATA(lo_client_proxy) = /iwfnd/cl_sutil_client_proxy=>get_instance( ).

    lo_client_proxy->web_request(
      EXPORTING
        it_request_header = lt_headers
      IMPORTING
        ev_status_code    = lv_status_code
        ev_status_text    = lv_status_text
        ev_content_type   = lv_content_type
        ev_response_body  = lv_response_body
        ev_error_text     = lv_error_text
    ).

    IF lv_response_body IS INITIAL.
      IF lv_error_text IS NOT INITIAL.
        zcx_gsu26gp9=>raise_meta_fetch_failed(
          iv_group_name = iv_group_id
          iv_odata_type = 'V4'
          iv_detail     = lv_error_text ).
      ELSEIF lv_status_code <> 200.
        zcx_gsu26gp9=>raise_meta_fetch_failed(
          iv_group_name = iv_group_id
          iv_odata_type = 'V4'
          iv_detail     = lv_status_text ).
      ENDIF.
    ENDIF.

    IF lv_status_code <> 200.
      DATA(lv_body) = cl_abap_codepage=>convert_from(
          source   = lv_response_body
          codepage = 'UTF-8' ).

      zcx_gsu26gp9=>raise_meta_fetch_failed(
          iv_group_name = iv_group_id
          iv_odata_type = 'V4'
          iv_detail     = lv_body ).
    ENDIF.

    rv_xml = cl_abap_codepage=>convert_from(
               source   = lv_response_body
               codepage = 'UTF-8' ).

  ENDMETHOD.
  METHOD fetch_metadata_xml_v4.

    DATA: lv_system_alias   TYPE /iwfnd/if_v4_routing_types=>ty_e_system_alias,
          lt_bep_group_info TYPE /iwfnd/if_v4_publishing_types=>ty_t_bep_group_info,
          ls_metadata       TYPE ty_metadata_v4.

    get_bep_group_info(
      EXPORTING iv_group_id       = iv_group_id
      IMPORTING ev_system_alias   = lv_system_alias
                et_bep_group_info = lt_bep_group_info ).

    FIELD-SYMBOLS: <ls_group>   TYPE /iwfnd/if_v4_publishing_types=>ty_s_bep_group_info,
                   <ls_service> TYPE /iwfnd/if_v4_publishing_types=>ty_s_bep_service_info.

    READ TABLE lt_bep_group_info ASSIGNING <ls_group> INDEX 1.
    IF sy-subrc <> 0. RETURN. ENDIF.
    LOOP AT <ls_group>-t_service_info ASSIGNING <ls_service>.
        TRY.
      DATA(lv_uri) = build_metadata_uri(
        iv_group_id     = iv_group_id
        iv_system_alias = lv_system_alias
        is_service      = <ls_service> ).

      DATA(lv_xml) = fetch_xml_by_uri(
        iv_group_id = iv_group_id
        iv_uri      = lv_uri ).

      ls_metadata-iv_service_name = CONV #( <ls_service>-service_id ).
      ls_metadata-metadata_xml    = lv_xml.
      APPEND ls_metadata TO rv_v4.
       CATCH zcx_gsu26gp9 INTO DATA(lx_meta).
       zcx_gsu26gp9=>raise_meta_fetch_failed(
          iv_group_name = iv_group_id
          iv_odata_type = 'V4'
          iv_detail     = lx_meta->get_text( ) ).
      ENDTRY.
    ENDLOOP.

  ENDMETHOD.
ENDCLASS.
