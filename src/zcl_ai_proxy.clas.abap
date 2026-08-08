CLASS zcl_ai_proxy DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_http_extension.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_route,
        provider TYPE zgp9_ai_cfg-provider,
        rfcdest  TYPE zgp9_ai_cfg-rfcdest,
        api_key  TYPE zgp9_ai_cfg-api_key,
      END OF ty_route.

    CONSTANTS:
      c_timeout_seconds TYPE i VALUE 120.

    METHODS parse_provider
      IMPORTING
        iv_path_info       TYPE string
      RETURNING
        VALUE(rv_provider) TYPE zgp9_ai_cfg-provider.

    METHODS get_route
      IMPORTING
        iv_provider     TYPE zgp9_ai_cfg-provider
      RETURNING
        VALUE(rs_route) TYPE ty_route.

    METHODS fail
      IMPORTING
        io_response TYPE REF TO if_http_response
        iv_status   TYPE i
        iv_reason   TYPE string
        iv_message  TYPE string.

    METHODS escape_json
      IMPORTING
        iv_text        TYPE string
      RETURNING
        VALUE(rv_text) TYPE string.
ENDCLASS.


CLASS zcl_ai_proxy IMPLEMENTATION.

  METHOD if_http_extension~handle_request.
    DATA lo_client TYPE REF TO if_http_client.

    DATA(lv_method) = server->request->get_header_field(
      name = '~request_method' ).
    TRANSLATE lv_method TO UPPER CASE.

    IF lv_method <> if_http_request=>co_request_method_post.
      server->response->set_header_field(
        name  = 'Allow'
        value = 'POST' ).

      fail(
        io_response = server->response
        iv_status   = 405
        iv_reason   = 'Method Not Allowed'
        iv_message  = 'Only POST is allowed.' ).
      RETURN.
    ENDIF.

    DATA(lv_path_info) = server->request->get_header_field(
      name = '~path_info' ).

    DATA(lv_provider) = parse_provider( lv_path_info ).

    IF lv_provider IS INITIAL.
      fail(
        io_response = server->response
        iv_status   = 404
        iv_reason   = 'Not Found'
        iv_message  = 'Unknown AI proxy route.' ).
      RETURN.
    ENDIF.

    DATA(ls_route) = get_route( lv_provider ).

    IF ls_route-rfcdest IS INITIAL
       OR ls_route-api_key IS INITIAL.
      fail(
        io_response = server->response
        iv_status   = 404
        iv_reason   = 'Not Found'
        iv_message  = 'AI provider is not configured.' ).
      RETURN.
    ENDIF.

    cl_http_client=>create_by_destination(
      EXPORTING
        destination              = ls_route-rfcdest
      IMPORTING
        client                   = lo_client
      EXCEPTIONS
        argument_not_found       = 1
        destination_not_found    = 2
        destination_no_authority = 3
        plugin_not_active        = 4
        internal_error           = 5
        OTHERS                   = 6 ).

    IF sy-subrc <> 0 OR lo_client IS NOT BOUND.
      fail(
        io_response = server->response
        iv_status   = 502
        iv_reason   = 'Bad Gateway'
        iv_message  = 'AI provider destination is unavailable.' ).
      RETURN.
    ENDIF.

    " Keep the fixed SM59 endpoint as the only outbound target.
    lo_client->propertytype_logon_popup =
      if_http_client=>co_disabled.

    lo_client->propertytype_redirect =
      if_http_client=>co_disabled.

    lo_client->propertytype_accept_compress =
      if_http_client=>co_disabled.

    lo_client->request->set_method(
      if_http_request=>co_request_method_post ).

    " Do not set a request URI here.
    " The complete endpoint must be set in the SM59 Path Prefix.

    DATA(lv_content_type) =
      server->request->get_header_field(
        name = 'Content-Type' ).

    IF lv_content_type IS INITIAL.
      lv_content_type = 'application/json'.
    ENDIF.

    DATA(lv_api_key) = CONV string( ls_route-api_key ).

    lo_client->request->set_header_field(
      name  = 'Authorization'
      value = |Bearer { lv_api_key }| ).

    lo_client->request->set_header_field(
      name  = 'Content-Type'
      value = lv_content_type ).

    " Preserve the original request bytes.
    DATA(lv_request_body) =
      server->request->get_data( ).

    lo_client->request->set_data(
      data = lv_request_body ).

    lo_client->send(
    EXPORTING
    timeout = c_timeout_seconds
    EXCEPTIONS
    http_communication_failure = 1
    http_invalid_state         = 2
    OTHERS                     = 3 ).

    IF sy-subrc <> 0.
      DATA(lv_send_subrc) = sy-subrc.
      DATA lv_error_code    TYPE i.
      DATA lv_error_message TYPE string.
      DATA(lv_is_timeout) = abap_false.

      IF lv_send_subrc = 1.
        lo_client->get_last_error(
          IMPORTING
            code    = lv_error_code
            message = lv_error_message ).

        TRANSLATE lv_error_message TO UPPER CASE.

        IF lv_error_message CS 'TIMEOUT'
           OR lv_error_message CS 'TIME OUT'
           OR lv_error_message CS 'TIMED OUT'.
          lv_is_timeout = abap_true.
        ENDIF.
      ENDIF.

      lo_client->close( ).

      IF lv_is_timeout = abap_true.
        fail(
          io_response = server->response
          iv_status   = 504
          iv_reason   = 'Gateway Timeout'
          iv_message  =
            'AI provider did not return a response in time.' ).
      ELSE.
        fail(
          io_response = server->response
          iv_status   = 502
          iv_reason   = 'Bad Gateway'
          iv_message  =
            'AI provider request could not be sent.' ).
      ENDIF.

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

      fail(
        io_response = server->response
        iv_status   = 504
        iv_reason   = 'Gateway Timeout'
        iv_message  =
          'AI provider did not return a response in time.' ).
      RETURN.
    ENDIF.

    DATA lv_status_code TYPE i.
    DATA lv_reason      TYPE string.

    lo_client->response->get_status(
      IMPORTING
        code   = lv_status_code
        reason = lv_reason ).

    " Read the binary response before closing the connection.
    DATA(lv_response_body) =
      lo_client->response->get_data( ).

    DATA(lv_response_type) =
      lo_client->response->get_header_field(
        name = 'Content-Type' ).

    DATA(lv_cache_control) =
      lo_client->response->get_header_field(
        name = 'Cache-Control' ).

    DATA(lv_retry_after) =
      lo_client->response->get_header_field(
        name = 'Retry-After' ).

    lo_client->close( ).

    " Relay the provider status.
    server->response->set_status(
      code   = lv_status_code
      reason = lv_reason ).

    IF lv_response_type IS NOT INITIAL.
      server->response->set_header_field(
        name  = 'Content-Type'
        value = lv_response_type ).
    ENDIF.

    IF lv_cache_control IS NOT INITIAL.
      server->response->set_header_field(
        name  = 'Cache-Control'
        value = lv_cache_control ).
    ENDIF.

    IF lv_retry_after IS NOT INITIAL.
      server->response->set_header_field(
        name  = 'Retry-After'
        value = lv_retry_after ).
    ENDIF.

    " Relay the original provider response bytes.
    server->response->set_data(
      data = lv_response_body ).
  ENDMETHOD.


  METHOD parse_provider.
    DATA(lv_path) = iv_path_info.

    SPLIT lv_path AT '?'
      INTO lv_path DATA(lv_query).

    SHIFT lv_path LEFT DELETING LEADING '/'.

    SPLIT lv_path AT '/'
      INTO DATA(lv_provider)
           DATA(lv_resource)
           DATA(lv_action)
           DATA(lv_extra).

    TRANSLATE lv_provider TO LOWER CASE.

    IF lv_resource <> 'chat'
       OR lv_action <> 'completions'
       OR lv_extra IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF lv_provider = 'groq'
       OR lv_provider = 'openrouter'.
      rv_provider = lv_provider.
    ENDIF.
  ENDMETHOD.


  METHOD get_route.
    SELECT SINGLE *
      FROM zgp9_ai_cfg
      WHERE provider = @iv_provider
      INTO @DATA(ls_config).

    IF sy-subrc = 0.
      MOVE-CORRESPONDING ls_config TO rs_route.
    ENDIF.
  ENDMETHOD.


  METHOD fail.
    io_response->set_status(
      code   = iv_status
      reason = iv_reason ).

    io_response->set_header_field(
      name  = 'Content-Type'
      value = 'application/json; charset=utf-8' ).

    io_response->set_header_field(
      name  = 'Cache-Control'
      value = 'no-store' ).

    DATA(lv_message) = escape_json( iv_message ).

    io_response->set_cdata(
      data = |\{"error":\{"message":"{ lv_message }"\}\}| ).
  ENDMETHOD.


  METHOD escape_json.
    rv_text = iv_text.

    REPLACE ALL OCCURRENCES OF '\'
      IN rv_text WITH '\\'.

    REPLACE ALL OCCURRENCES OF '"'
      IN rv_text WITH '\"'.

    REPLACE ALL OCCURRENCES OF
      cl_abap_char_utilities=>cr_lf
      IN rv_text WITH '\n'.

    REPLACE ALL OCCURRENCES OF
      cl_abap_char_utilities=>newline
      IN rv_text WITH '\n'.

    REPLACE ALL OCCURRENCES OF
      cl_abap_char_utilities=>horizontal_tab
      IN rv_text WITH '\t'.
  ENDMETHOD.

ENDCLASS.
