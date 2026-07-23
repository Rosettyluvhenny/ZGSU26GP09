CLASS zcl_ce_service_metadata DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.

ENDCLASS.

CLASS zcl_ce_service_metadata IMPLEMENTATION.

  METHOD if_rap_query_provider~select.

    DATA lt_result TYPE STANDARD TABLE OF ZC_ServiceMetadataFull_V4 WITH EMPTY KEY.

    " ---- lấy toàn bộ parameter, Gateway đã đảm bảo đủ 5 param mới tới được đây ----
    DATA(lt_params) = io_request->get_parameters( ).

    DATA(lv_group_id) = lt_params[ parameter_name = 'P_GROUP_ID' ]-value.
    DATA(lv_service_id) = lt_params[ parameter_name = 'P_SERVICE_ID' ]-value.
    DATA(lv_repo_id) = lt_params[ parameter_name = 'P_REPOSITORY_ID' ]-value.
    DATA(lv_version) = lt_params[ parameter_name = 'P_SERVICE_VERSION' ]-value.
    DATA(lv_sys_alias) = lt_params[ parameter_name = 'P_SYSTEM_ALIAS' ]-value.

    TRY.
        DATA(ls_service_info) = VALUE /iwfnd/if_v4_publishing_types=>ty_s_bep_service_info(
          service_id      = CONV #( lv_service_id )
          repository_id   = CONV #( lv_repo_id )
          service_version = CONV #( lv_version ) ).

        DATA(lv_uri) = zcl_dtl_metadata_provider=>build_metadata_uri(
                          iv_group_id     = CONV #( lv_group_id )
                          iv_system_alias = CONV #( lv_sys_alias )
                          is_service      = ls_service_info ).

        DATA(lv_xml) = zcl_dtl_metadata_provider=>fetch_xml_by_uri(
                          iv_group_id = CONV #( lv_group_id )
                          iv_uri      = lv_uri ).
        DATA(lv_node) = zcl_node_parser=>parse(
                              iv_xml       = lv_xml
                              iv_detail_id = CONV #( lv_service_id )
                            ).
      CATCH cx_root INTO DATA(lx_error).
        DATA lv_message TYPE string.

        MESSAGE e201(zmg_gsu26gsp09)
            WITH lv_service_id
            INTO lv_message.

        APPEND VALUE #(
        serviceid   = lv_service_id
        message = lv_message
         ) TO lt_result.

        io_response->set_data( lt_result ).
        RETURN.
    ENDTRY.

    APPEND VALUE #(
      serviceid   = lv_service_id
      metadataxml = lv_xml
    ) TO lt_result.
    DATA(lv_offset)    = io_request->get_paging( )->get_offset( ).
    DATA(lv_page_size) = io_request->get_paging( )->get_page_size( ).

    DATA(lt_page) = lt_result.

    IF lv_offset >= lines( lt_page ).
      CLEAR lt_page.
    ELSE.
      IF lv_offset > 0.
        DELETE lt_page FROM 1 TO lv_offset.
      ENDIF.
      IF lv_page_size <> if_rap_query_paging=>page_size_unlimited
         AND lv_page_size > 0
         AND lines( lt_page ) > lv_page_size.
        DELETE lt_page FROM lv_page_size + 1.
      ENDIF.
    ENDIF.
    io_response->set_data( lt_result ).

  ENDMETHOD.

ENDCLASS.
