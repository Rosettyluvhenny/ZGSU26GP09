CLASS zcl_ce_service_metadata_v2 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.

ENDCLASS.

CLASS zcl_ce_service_metadata_v2 IMPLEMENTATION.

  METHOD if_rap_query_provider~select.

    DATA lt_result TYPE STANDARD TABLE OF ZC_ServiceMetadataFull_V2 WITH EMPTY KEY.

    " ---- lấy toàn bộ parameter, Gateway đã đảm bảo đủ 5 param mới tới được đây ----
    DATA(lt_params) = io_request->get_parameters( ).

    DATA(lv_group_id) = lt_params[ parameter_name = 'P_GROUP_ID' ]-value.
    DATA(lv_version) = lt_params[ parameter_name = 'P_SERVICE_VERSION' ]-value.
    DATA(lv_namespace) = lt_params[ parameter_name = 'P_NAMESPACE' ]-value.

    TRY.
      DATA(lv_xml) = zcl_dtl_metadata_provider=>fetch_metadata_xml_v2(
                             iv_service_name = CONV #( lv_group_id )
                             iv_version      = CONV #( lv_version )
                             iv_namespace = CONV #( lv_namespace ) ).


      CATCH cx_root INTO DATA(lx_error).
        DATA lv_message TYPE string.

        MESSAGE e201(zmg_gsu26gsp09)
            WITH lv_group_id
            INTO lv_message.

        APPEND VALUE #(
        ServiceId   = lv_group_id
        message = lv_message
         ) TO lt_result.
        RETURN.

      io_response->set_data( lt_result ).

      RETURN.
    ENDTRY.

    APPEND VALUE #(
      serviceid   = lv_group_id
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
    io_response->set_data( lt_page ).

  ENDMETHOD.

ENDCLASS.
