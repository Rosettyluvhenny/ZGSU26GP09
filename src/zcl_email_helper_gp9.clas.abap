CLASS zcl_email_helper_gp9 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_recipient_status,
        email    TYPE string,
        status   TYPE string,
        response TYPE string,
      END OF ty_recipient_status,
      tt_recipient_status TYPE STANDARD TABLE OF ty_recipient_status
                          WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_send_result,
        success      TYPE abap_bool,
        message      TYPE string,
        failed_recip TYPE string,
        recipients   TYPE tt_recipient_status,
      END OF ty_send_result.

    TYPES:
      BEGIN OF ty_attachment,
        filename       TYPE string,
        mimetype       TYPE string,
        content_base64 TYPE string,
      END OF ty_attachment,
      tt_attachment TYPE STANDARD TABLE OF ty_attachment WITH EMPTY KEY.

    CLASS-METHODS send_html_email
      IMPORTING
        iv_html          TYPE string
        iv_recipients    TYPE string
        iv_subject       TYPE string
      RETURNING
        VALUE(rs_result) TYPE ty_send_result.

    CLASS-METHODS send_via_sendgrid
      IMPORTING
        iv_html          TYPE string
        iv_recipients    TYPE string
        iv_subject       TYPE string
        it_attachments   TYPE tt_attachment OPTIONAL
      RETURNING
        VALUE(rs_result) TYPE ty_send_result.

  PRIVATE SECTION.

    CLASS-METHODS get_config_value
      IMPORTING
        iv_config_id    TYPE zgp9_mail_config-config_id
      RETURNING
        VALUE(rv_value) TYPE string.

    CLASS-METHODS split_recipients
      IMPORTING
        iv_recipients    TYPE string
      RETURNING
        VALUE(rt_emails) TYPE string_table.

    CLASS-METHODS validate_email
      IMPORTING
        iv_email        TYPE string
      RETURNING
        VALUE(rv_valid) TYPE abap_bool.

    CLASS-METHODS escape_json_string
      IMPORTING
        iv_input         TYPE string
      RETURNING
        VALUE(rv_output) TYPE string.

ENDCLASS.


CLASS zcl_email_helper_gp9 IMPLEMENTATION.

  METHOD send_html_email.

    rs_result-success = abap_true.

    DATA(lt_emails) = split_recipients( iv_recipients ).

    IF lt_emails IS INITIAL.
      MESSAGE ID 'ZMG_GSU26GSP09' TYPE 'E' NUMBER '802'
        INTO DATA(lv_msg_802).
      rs_result-success = abap_false.
      rs_result-message = lv_msg_802.
      RETURN.
    ENDIF.

    TRY.

        DATA(lo_send_request) = cl_bcs=>create_persistent( ).

        DATA lt_html_lines TYPE soli_tab.
        DATA lv_offset     TYPE i VALUE 0.
        DATA lv_total      TYPE i.
        DATA lv_chunk      TYPE soli.

        lv_total = strlen( iv_html ).

        WHILE lv_offset < lv_total.

          DATA(lv_remaining) = lv_total - lv_offset.
          DATA(lv_take) = COND i(
            WHEN lv_remaining >= 255 THEN 255
            ELSE lv_remaining ).

          lv_chunk-line = iv_html+lv_offset(lv_take).
          APPEND lv_chunk TO lt_html_lines.
          lv_offset += lv_take.

        ENDWHILE.

        DATA(lo_document) = cl_document_bcs=>create_document(
          i_type    = 'HTM'
          i_subject = CONV #( iv_subject )
          i_length  = CONV #( lv_total )
          i_text    = lt_html_lines ).

        lo_send_request->set_document( lo_document ).

        DATA lv_failed TYPE string.

        LOOP AT lt_emails INTO DATA(lv_email).

          IF validate_email( lv_email ) = abap_false.
            lv_failed = lv_failed && lv_email && '; '.
            CONTINUE.
          ENDIF.

          DATA(lo_recipient) =
            cl_cam_address_bcs=>create_internet_address(
              i_address_string = CONV #( lv_email ) ).

          lo_send_request->add_recipient(
            EXPORTING
              i_recipient = lo_recipient
              i_express   = abap_true ).

        ENDLOOP.

        rs_result-failed_recip = lv_failed.

        DATA(lo_sender) =
          cl_sapuser_bcs=>create( i_user = sy-uname ).

        lo_send_request->set_sender( lo_sender ).
        lo_send_request->send( i_with_error_screen = abap_false ).

        COMMIT WORK.

        IF lv_failed IS NOT INITIAL.

          MESSAGE ID 'ZMG_GSU26GSP09' TYPE 'I' NUMBER '809'
            INTO DATA(lv_msg_809)
            WITH lv_failed.

          rs_result-message = lv_msg_809.

        ELSE.

          MESSAGE ID 'ZMG_GSU26GSP09' TYPE 'S' NUMBER '810'
            INTO DATA(lv_msg_810).

          rs_result-message = lv_msg_810.

        ENDIF.

      CATCH cx_bcs INTO DATA(lx_bcs).

        rs_result-success = abap_false.
        rs_result-message = lx_bcs->get_text( ).
        ROLLBACK WORK.

    ENDTRY.

  ENDMETHOD.


  METHOD send_via_sendgrid.

    rs_result-success = abap_true.

    " 1. Config
    DATA(lv_api_key)     = get_config_value( 'API_KEY' ).
    DATA(lv_sender_mail) = get_config_value( 'SENDER_EMAIL' ).
    DATA(lv_sender_name) = get_config_value( 'SENDER_NAME' ).

    IF lv_api_key IS INITIAL
       OR lv_sender_mail IS INITIAL.

      MESSAGE ID 'ZMG_GSU26GSP09' TYPE 'E' NUMBER '801'
        INTO DATA(lv_msg_801).

      rs_result-success = abap_false.
      rs_result-message = lv_msg_801.
      RETURN.

    ENDIF.

    IF lv_sender_name IS INITIAL.
      lv_sender_name = 'OData Registry System'.
    ENDIF.

    " 2. Validate recipients
    DATA(lt_emails) = split_recipients( iv_recipients ).

    IF lt_emails IS INITIAL.

      MESSAGE ID 'ZMG_GSU26GSP09' TYPE 'E' NUMBER '802'
        INTO DATA(lv_msg_802).

      rs_result-success = abap_false.
      rs_result-message = lv_msg_802.
      RETURN.

    ENDIF.

    DATA lv_invalid_list TYPE string.

    LOOP AT lt_emails INTO DATA(lv_check_email).

      IF validate_email( lv_check_email ) = abap_false.

        IF lv_invalid_list IS NOT INITIAL.
          lv_invalid_list = lv_invalid_list && `; `.
        ENDIF.

        lv_invalid_list = lv_invalid_list && lv_check_email.

        APPEND VALUE #(
          email    = lv_check_email
          status   = 'INVALID_FORMAT'
          response = 'Invalid email format'
        ) TO rs_result-recipients.

      ENDIF.

    ENDLOOP.

    IF lv_invalid_list IS NOT INITIAL.

      rs_result-success      = abap_false.
      rs_result-failed_recip = lv_invalid_list.
      rs_result-message =
        |Invalid email recipient(s): { lv_invalid_list }|.

      RETURN.

    ENDIF.

    " 3. Build recipients JSON
    DATA lv_to_json TYPE string.

    LOOP AT lt_emails INTO DATA(lv_email).

      APPEND VALUE #(
        email  = lv_email
        status = 'SENDING'
      ) TO rs_result-recipients.

      IF lv_to_json IS NOT INITIAL.
        lv_to_json = lv_to_json && `,`.
      ENDIF.

      lv_to_json =
        lv_to_json &&
        `{"email":"` &&
        escape_json_string( lv_email ) &&
        `"}`.

    ENDLOOP.

    DATA(lv_html_escaped) =
      escape_json_string( iv_html ).

    DATA(lv_subj_escaped) =
      escape_json_string( iv_subject ).

    " 4. Build attachment JSON
    DATA lv_attach_json TYPE string.

    LOOP AT it_attachments INTO DATA(ls_attach).

      IF ls_attach-content_base64 IS INITIAL.
        CONTINUE.
      ENDIF.

      IF lv_attach_json IS NOT INITIAL.
        lv_attach_json = lv_attach_json && `,`.
      ENDIF.

      lv_attach_json =
        lv_attach_json &&
        `{"content":"` &&
        ls_attach-content_base64 &&
        `","filename":"` &&
        escape_json_string( ls_attach-filename ) &&
        `","type":"` &&
        escape_json_string( ls_attach-mimetype ) &&
        `","disposition":"attachment"}`.

    ENDLOOP.

    " 5. Mail Send payload
    DATA(lv_json) =
      `{"personalizations":[{"to":[` &&
      lv_to_json &&
      `]}],` &&
      `"from":{"email":"` &&
      escape_json_string( lv_sender_mail ) &&
      `","name":"` &&
      escape_json_string( lv_sender_name ) &&
      `"},` &&
      `"subject":"` &&
      lv_subj_escaped &&
      `",` &&
      `"content":[{"type":"text/html","value":"` &&
      lv_html_escaped &&
      `"}]` &&
      COND string(
        WHEN lv_attach_json IS NOT INITIAL
        THEN `,"attachments":[` && lv_attach_json && `]`
        ELSE `` ) &&
      `}`.

    " 6. POST /mail/send
    TRY.

        DATA lo_http_client TYPE REF TO if_http_client.

        cl_http_client=>create_by_destination(
          EXPORTING
            destination           = 'ZSENDGRID_API'
          IMPORTING
            client                = lo_http_client
          EXCEPTIONS
            argument_not_found    = 1
            destination_not_found = 2
            internal_error        = 3
            plugin_not_active     = 4
            OTHERS                = 5 ).

        IF sy-subrc <> 0.

          MESSAGE ID 'ZMG_GSU26GSP09' TYPE 'E' NUMBER '804'
            INTO DATA(lv_msg_804)
            WITH CONV symsgv( sy-subrc ).

          rs_result-success = abap_false.
          rs_result-message = lv_msg_804.
          RETURN.

        ENDIF.

        lo_http_client->request->set_method( 'POST' ).

        " SM59 ZSENDGRID_API đã có Path Prefix = /v3
        lo_http_client->request->set_header_field(
          name  = '~request_uri'
          value = '/mail/send' ).

        lo_http_client->request->set_header_field(
          name  = 'Authorization'
          value = |Bearer { lv_api_key }| ).

        lo_http_client->request->set_header_field(
          name  = 'Content-Type'
          value = 'application/json' ).

        lo_http_client->request->set_cdata( lv_json ).

        lo_http_client->send(
          EXCEPTIONS
            http_communication_failure = 1
            http_invalid_state         = 2
            OTHERS                     = 3 ).

        IF sy-subrc <> 0.

          MESSAGE ID 'ZMG_GSU26GSP09' TYPE 'E' NUMBER '805'
            INTO DATA(lv_msg_805).

          rs_result-success = abap_false.
          rs_result-message = lv_msg_805.

          lo_http_client->close( ).
          RETURN.

        ENDIF.

        lo_http_client->receive(
          EXCEPTIONS
            http_communication_failure = 1
            http_invalid_state         = 2
            http_processing_failed     = 3
            OTHERS                     = 4 ).

        IF sy-subrc <> 0.

          rs_result-success = abap_false.
          rs_result-message =
            |SendGrid receive failed, sy-subrc={ sy-subrc }|.

          lo_http_client->close( ).
          RETURN.

        ENDIF.

        DATA lv_status_code TYPE i.
        DATA lv_reason      TYPE string.

        lo_http_client->response->get_status(
          IMPORTING
            code   = lv_status_code
            reason = lv_reason ).

        IF lv_status_code = 202.

          LOOP AT rs_result-recipients
            ASSIGNING FIELD-SYMBOL(<rec>).

            <rec>-status   = 'ACCEPTED'.
            <rec>-response = 'Accepted by SendGrid'.

          ENDLOOP.

          rs_result-success = abap_true.

          MESSAGE ID 'ZMG_GSU26GSP09' TYPE 'S' NUMBER '810'
            INTO DATA(lv_msg_810_sendgrid).

          rs_result-message = lv_msg_810_sendgrid.

        ELSE.

          DATA(lv_body) =
            lo_http_client->response->get_cdata( ).

          MESSAGE ID 'ZMG_GSU26GSP09' TYPE 'E' NUMBER '806'
            INTO DATA(lv_msg_806)
            WITH CONV symsgv( lv_status_code )
                 lv_reason.

          rs_result-success = abap_false.

          IF lv_body IS NOT INITIAL.
            rs_result-message =
              |{ lv_msg_806 } Body: { lv_body }|.
          ELSE.
            rs_result-message = lv_msg_806.
          ENDIF.

        ENDIF.

        lo_http_client->close( ).

      CATCH cx_root INTO DATA(lx_http).

        rs_result-success = abap_false.
        rs_result-message = lx_http->get_text( ).

    ENDTRY.

  ENDMETHOD.


  METHOD get_config_value.

    SELECT SINGLE config_value
      FROM zgp9_mail_config
      WHERE config_id = @iv_config_id
      INTO @DATA(lv_raw).

    IF sy-subrc = 0.
      rv_value = condense( lv_raw ).
    ELSE.
      rv_value = ''.
    ENDIF.

  ENDMETHOD.


  METHOD escape_json_string.

    rv_output = iv_input.

    REPLACE ALL OCCURRENCES OF `\`
      IN rv_output WITH `\\`.

    REPLACE ALL OCCURRENCES OF `"`
      IN rv_output WITH `\"`.

    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf
      IN rv_output WITH `\n`.

    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline
      IN rv_output WITH `\n`.

    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab
      IN rv_output WITH `\t`.

  ENDMETHOD.


  METHOD split_recipients.

    DATA(lv_normalized) = iv_recipients.

    REPLACE ALL OCCURRENCES OF ','
      IN lv_normalized WITH ';'.

    SPLIT lv_normalized AT ';'
      INTO TABLE rt_emails.

    LOOP AT rt_emails
      ASSIGNING FIELD-SYMBOL(<email>).

      <email> = condense( <email> ).

    ENDLOOP.

    DELETE rt_emails
      WHERE table_line IS INITIAL.

  ENDMETHOD.


  METHOD validate_email.

    DATA(lv_at_pos) =
      find(
        val = iv_email
        sub = '@' ).

    IF lv_at_pos <= 0.
      rv_valid = abap_false.
      RETURN.
    ENDIF.

    DATA(lv_after_at) =
      iv_email+lv_at_pos.

    DATA(lv_dot_pos) =
      find(
        val = lv_after_at
        sub = '.' ).

    rv_valid =
      COND #(
        WHEN lv_dot_pos > 0
        THEN abap_true
        ELSE abap_false ).

  ENDMETHOD.

ENDCLASS.

