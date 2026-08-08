CLASS lsc_zi_registry DEFINITION INHERITING FROM cl_abap_behavior_saver.

  PROTECTED SECTION.

    METHODS save_modified REDEFINITION.

ENDCLASS.

CLASS lsc_zi_registry IMPLEMENTATION.

  METHOD save_modified.
    IF zcl_log_registry=>has_log_tasks( ) .
      zcl_log_registry=>write_log_success( ).

    ENDIF.
  ENDMETHOD.

ENDCLASS.

CLASS lhc_detail DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.

*    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
*      IMPORTING keys REQUEST requested_authorizations FOR Detail RESULT result.

    METHODS getParseMetadata FOR MODIFY
      IMPORTING keys FOR ACTION Detail~getParseMetadata RESULT result.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Detail RESULT result.
    METHODS getNodeTree FOR MODIFY
      IMPORTING keys FOR ACTION Detail~getNodeTree RESULT result.
    METHODS compareNodeTree FOR MODIFY
      IMPORTING keys FOR ACTION Detail~compareNodeTree RESULT result.
    METHODS sendEmail FOR MODIFY
      IMPORTING keys FOR ACTION Detail~sendEmail RESULT result.

ENDCLASS.

CLASS lhc_detail IMPLEMENTATION.

  METHOD getParseMetadata.
    DATA lt_logs TYPE ztlogtask.

    " static action -> đọc theo %param-detailid, không còn %tky đầu vào
    READ ENTITIES OF zi_registry IN LOCAL MODE
      ENTITY Detail
      FIELDS ( DetailId MetadataXml )
      WITH VALUE #( FOR ls_key IN keys ( DetailId = ls_key-%param-detailid ) )
      RESULT DATA(lt_detail).

    LOOP AT lt_detail ASSIGNING FIELD-SYMBOL(<ls_detail>).
      READ TABLE keys WITH KEY %param-detailid = <ls_detail>-DetailId
        ASSIGNING FIELD-SYMBOL(<ls_req_key>).
      CHECK sy-subrc = 0.

      TRY.
          DATA(lv_metadata_xml) = zcl_version_generator=>gzip_to_xml( iv_gzip = <ls_detail>-metadataxml ).
          APPEND VALUE #(
                          %cid   = <ls_req_key>-%cid
                         %param = VALUE #(
                             DetailId    = <ls_detail>-DetailId
                             MetadataXml = lv_metadata_xml
                      ) ) TO result.
        CATCH zcx_gsu26gp9 INTO DATA(lo_parse_meta_ex).
          APPEND VALUE #( %cid = <ls_req_key>-%cid ) TO failed-registry.

          zcl_log_registry=>clear_log_tasks( ).
          APPEND VALUE #(
            object_id      = <ls_detail>-DetailId
            object_id_type = zcl_log_registry=>gc_detail_type
            action_type    = zcl_log_registry=>gc_action_view
            log_result     = zcl_log_registry=>gc_result_fail
            remarks        = |GET Detail { <ls_detail>-DetailId } fail: { lo_parse_meta_ex->get_text( ) }|
          ) TO lt_logs.
          zcl_log_registry=>write_log_fail( lt_logs ).
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_global_authorizations.
  ENDMETHOD.

  METHOD getNodeTree.
    DATA lt_logs TYPE ztlogtask.

    " static action -> read by %param
    READ ENTITIES OF zi_registry IN LOCAL MODE
      ENTITY Detail
      FIELDS ( DetailId MetadataXml )
      WITH VALUE #( FOR ls_key IN keys ( DetailId = ls_key-%param-detailid ) )
      RESULT DATA(lt_detail).

    LOOP AT lt_detail ASSIGNING FIELD-SYMBOL(<ls_detail>).
      READ TABLE keys WITH KEY %param-detailid = <ls_detail>-DetailId
        ASSIGNING FIELD-SYMBOL(<ls_req_key>).
      CHECK sy-subrc = 0.
      TRY.
          DATA(lv_metadata_xml) = zcl_version_generator=>gzip_to_xml( iv_gzip = <ls_detail>-metadataxml ).
          DATA(node_tree) = zcl_node_parser=>parse(
                              iv_xml       = lv_metadata_xml
                              iv_detail_id = <ls_detail>-DetailId
                            ).

          APPEND VALUE #(
                         %cid   = <ls_req_key>-%cid
                         %param = VALUE #(
                            nodetree = node_tree-nodes
                      ) ) TO result.
        CATCH zcx_gsu26gp9 INTO DATA(lo_node_tree_ex).
          APPEND VALUE #( %cid = <ls_req_key>-%cid ) TO failed-registry.

          " ── Fail log: a buffered success entry for this key (if any
          "    was registered upstream) must not survive a failed action,
          " ── so the whole buffer is dropped before writing the fail log. ──
          zcl_log_registry=>clear_log_tasks( ).
          APPEND VALUE #(
            object_id      = <ls_detail>-DetailId
            object_id_type = zcl_log_registry=>gc_detail_type
            action_type    = zcl_log_registry=>gc_action_view
            log_result     = zcl_log_registry=>gc_result_fail
            remarks        = |Parse metadata failed: { lo_node_tree_ex->get_text( ) }|
          ) TO lt_logs.
          zcl_log_registry=>write_log_fail( lt_logs ).
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD compareNodeTree.
    DATA lt_logs TYPE ztlogtask.
    DATA lt_base_keys TYPE TABLE FOR READ IMPORT zi_registry\\Detail.
    LOOP AT keys INTO DATA(ls_base_key).
      APPEND VALUE #( DetailId = ls_base_key-%param-BaseDetailId ) TO lt_base_keys.
    ENDLOOP.

    READ ENTITIES OF zi_registry IN LOCAL MODE
      ENTITY Detail
      FIELDS ( DetailId GroupId ServiceDefId MetadataXml )
      WITH lt_base_keys
      RESULT DATA(lt_base_detail).

    " ── STEP 2: read the COMPARE detail — the second DetailId arrives
    "    via the action parameter (keys-%param-compare_detail_id) ──
    DATA lt_compare_keys TYPE TABLE FOR READ IMPORT zi_registry\\Detail.
    LOOP AT keys INTO DATA(ls_compare_key).
      APPEND VALUE #( DetailId = ls_compare_key-%param-CompareDetailId ) TO lt_compare_keys.
    ENDLOOP.

    READ ENTITIES OF zi_registry IN LOCAL MODE
      ENTITY Detail
      FIELDS ( DetailId GroupId ServiceDefId MetadataXml )
      WITH lt_compare_keys
      RESULT DATA(lt_compare_detail).

    LOOP AT keys INTO DATA(ls_key).

      DATA(lv_base_detail_id) = ls_key-%param-BaseDetailId.
      DATA(lv_compare_detail_id) = ls_key-%param-CompareDetailId.
      ASSIGN lt_base_detail[ KEY entity COMPONENTS DetailId = lv_base_detail_id ] TO FIELD-SYMBOL(<ls_base>).
      IF sy-subrc <> 0.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-detail.
        APPEND VALUE #(
          %cid = ls_key-%cid
          %msg = new_message(
                   id       = 'ZMG_GSU26GSP09'
                   number   = '117'
                   severity = if_abap_behv_message=>severity-error )
        ) TO reported-detail.
        CONTINUE.
      ENDIF.

      ASSIGN lt_compare_detail[ KEY entity COMPONENTS DetailId = lv_compare_detail_id ] TO FIELD-SYMBOL(<ls_compare>).
      IF sy-subrc <> 0.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-detail.
        APPEND VALUE #(
          %cid = ls_key-%cid
          %msg = new_message(
                   id       = 'ZMG_GSU26GSP09'
                   number   = '118'
                   v1       = CONV symsgv( lv_compare_detail_id )
                   severity = if_abap_behv_message=>severity-error )
        ) TO reported-detail.

        zcl_log_registry=>clear_log_tasks( ).
        APPEND VALUE #(
          object_id      = <ls_base>-DetailId
          object_id_type = zcl_log_registry=>gc_detail_type
          action_type    = zcl_log_registry=>gc_action_compare
          log_result     = zcl_log_registry=>gc_result_fail
          remarks        = |Compare Detail { <ls_base>-DetailId } fail: compare Detail { lv_compare_detail_id } not found|
        ) TO lt_logs.
        zcl_log_registry=>write_log_fail( lt_logs ).
        CONTINUE.
      ENDIF.

      " ── STEP 3: verify GroupId and ServiceDefId match ──
      IF <ls_base>-GroupId <> <ls_compare>-GroupId
         OR <ls_base>-ServiceDefId <> <ls_compare>-ServiceDefId.

        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-detail.
        APPEND VALUE #(
          %cid = ls_key-%cid
          %msg = new_message(
                   id       = 'ZMG_GSU26GSP09'
                   number   = '119'
                   severity = if_abap_behv_message=>severity-error )
        ) TO reported-detail.

        zcl_log_registry=>clear_log_tasks( ).
        APPEND VALUE #(
          object_id      = <ls_base>-DetailId
          object_id_type = zcl_log_registry=>gc_detail_type
          action_type    = zcl_log_registry=>gc_action_compare
          log_result     = zcl_log_registry=>gc_result_fail
          remarks        = |Compare Detail { <ls_base>-DetailId } fail: GroupId/ServiceDefId mismatch with { <ls_compare>-DetailId }|
        ) TO lt_logs.
        zcl_log_registry=>write_log_fail( lt_logs ).
        CONTINUE.
      ENDIF.

      " ── STEP 4: decode both metadata XMLs — same logic as getParseMetadata ──
      TRY.
          DATA(lv_base_xml)    = zcl_version_generator=>gzip_to_xml( iv_gzip = <ls_base>-metadataxml ).
          DATA(lv_compare_xml) = zcl_version_generator=>gzip_to_xml( iv_gzip = <ls_compare>-metadataxml ).

        CATCH zcx_gsu26gp9 INTO DATA(lo_decode_ex).
          APPEND VALUE #( %cid = ls_key-%cid ) TO failed-detail.
          APPEND VALUE #(
            %cid = ls_key-%cid
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = lo_decode_ex->get_text( ) )
          ) TO reported-detail.

          zcl_log_registry=>clear_log_tasks( ).
          APPEND VALUE #(
            object_id      = <ls_base>-DetailId
            object_id_type = zcl_log_registry=>gc_detail_type
            action_type    = zcl_log_registry=>gc_action_compare
            log_result     = zcl_log_registry=>gc_result_fail
            remarks        = |Compare Detail { <ls_base>-DetailId } fail: metadata decode error: { lo_decode_ex->get_text( ) }|
          ) TO lt_logs.
          zcl_log_registry=>write_log_fail( lt_logs ).
          CONTINUE.
      ENDTRY.

      " ── STEP 5: Parse node ──
      TRY.
          DATA(lt_node_tree_base) = zcl_node_parser=>parse(
                                iv_xml       = lv_base_xml
                                iv_detail_id = <ls_base>-DetailId
                              ).
          DATA(lt_node_tree_compare) = zcl_node_parser=>parse(
                                iv_xml       = lv_compare_xml
                                iv_detail_id = <ls_compare>-DetailId
                              ).
        CATCH zcx_gsu26gp9 INTO DATA(lo_parse_ex).
          APPEND VALUE #( %cid = ls_key-%cid ) TO failed-detail.
          APPEND VALUE #(
            %cid = ls_key-%cid
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = lo_parse_ex->get_text( ) )
          ) TO reported-detail.

          zcl_log_registry=>clear_log_tasks( ).
          APPEND VALUE #(
            object_id      = <ls_base>-DetailId
            object_id_type = zcl_log_registry=>gc_detail_type
            action_type    = zcl_log_registry=>gc_action_compare
            log_result     = zcl_log_registry=>gc_result_fail
            remarks        = |Compare Detail { <ls_base>-DetailId } fail: parsenode error: { lo_parse_ex->get_text( ) }|
          ) TO lt_logs.
          zcl_log_registry=>write_log_fail( lt_logs ).
          CONTINUE.
      ENDTRY.

      "STEP 6: Compare
      TRY.
          DATA(ls_result) = zcl_compare_engine=>compare_nodes(
            it_old_nodes = lt_node_tree_base-nodes
            it_new_nodes = lt_node_tree_compare-nodes
          ).
        CATCH zcx_gsu26gp9 INTO DATA(lo_compare_ex).
          APPEND VALUE #( %cid = ls_key-%cid ) TO failed-detail.
          APPEND VALUE #(
            %cid = ls_key-%cid
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = lo_compare_ex->get_text( ) )
          ) TO reported-detail.

          zcl_log_registry=>clear_log_tasks( ).
          APPEND VALUE #(
            object_id      = <ls_base>-DetailId
            object_id_type = zcl_log_registry=>gc_detail_type
            action_type    = zcl_log_registry=>gc_action_compare
            log_result     = zcl_log_registry=>gc_result_fail
            remarks        = |Compare Detail { <ls_base>-DetailId } fail: compare error: { lo_compare_ex->get_text( ) }|
          ) TO lt_logs.
          zcl_log_registry=>write_log_fail( lt_logs ).
          CONTINUE.
      ENDTRY.

      APPEND VALUE #(
        %cid   = ls_key-%cid
        %param = ls_result
      ) TO result.

    ENDLOOP.
  ENDMETHOD.

METHOD sendEmail.

  DATA lt_logs TYPE ztlogtask.

  " ── 1. Input ────────────────────────────────────────────────────
  READ TABLE keys INTO DATA(ls_key) INDEX 1.

  IF sy-subrc <> 0.
    RETURN.
  ENDIF.

  DATA(lv_param) = ls_key-%param.


  " ── 2. Required fields ─────────────────────────────────────────
  IF lv_param-HtmlContent IS INITIAL.

    DATA lv_html_err_msg TYPE string.

    MESSAGE e002(zmg_gsu26gsp09)
      WITH 'HtmlContent'
      INTO lv_html_err_msg.

    APPEND VALUE #(
      %cid = ls_key-%cid
    ) TO failed-detail.

    APPEND VALUE #(
      %cid = ls_key-%cid
      %msg = new_message_with_text(
               severity = if_abap_behv_message=>severity-error
               text     = lv_html_err_msg )
    ) TO reported-detail.

    RETURN.

  ENDIF.


  IF lv_param-Recipients IS INITIAL.

    DATA lv_recip_err_msg TYPE string.

    MESSAGE e002(zmg_gsu26gsp09)
      WITH 'Recipients'
      INTO lv_recip_err_msg.

    APPEND VALUE #(
      %cid = ls_key-%cid
    ) TO failed-detail.

    APPEND VALUE #(
      %cid = ls_key-%cid
      %msg = new_message_with_text(
               severity = if_abap_behv_message=>severity-error
               text     = lv_recip_err_msg )
    ) TO reported-detail.

    RETURN.

  ENDIF.


  " ── 3. Subject ─────────────────────────────────────────────────
  DATA(lv_subject) =
    COND string(
      WHEN lv_param-Subject IS NOT INITIAL
      THEN lv_param-Subject
      ELSE
        |OData Metadata Compare Report - | &&
        |{ sy-datum+6(2) }/{ sy-datum+4(2) }/{ sy-datum(4) } | &&
        |{ sy-uzeit(2) }:{ sy-uzeit+2(2) }:{ sy-uzeit+4(2) }| ).


  " ── 4. Optional Version XML attachment ─────────────────────────
  DATA lt_attachments TYPE zcl_email_helper_gp9=>tt_attachment.

  " Dùng DetailId thật làm OBJECT_ID của audit log.
  DATA lv_log_object_id TYPE zgp9_vrs_detail-detail_id.

  IF lv_param-AttachVersionId IS NOT INITIAL.

    SELECT SINGLE
           detail_id,
           metadata_xml,
           service_def_id
      FROM zgp9_vrs_detail
      WHERE version_id = @lv_param-AttachVersionId
      INTO @DATA(ls_detail).

    IF sy-subrc = 0.

      lv_log_object_id = ls_detail-detail_id.

      IF ls_detail-metadata_xml IS NOT INITIAL.

        " METADATA_XML trong DB là RAWSTRING chứa GZIP.
        " Decompress về XML binary trước khi Base64 để attach .xml.
        DATA lv_xml_raw TYPE xstring.

        TRY.

            cl_abap_gzip=>decompress_binary(
              EXPORTING
                gzip_in = ls_detail-metadata_xml
              IMPORTING
                raw_out = lv_xml_raw ).

          CATCH cx_root INTO DATA(lx_gzip).

            APPEND VALUE #(
              %cid = ls_key-%cid
            ) TO failed-detail.

            APPEND VALUE #(
              %cid = ls_key-%cid
              %msg = new_message_with_text(
                       severity = if_abap_behv_message=>severity-error
                       text     = lx_gzip->get_text( ) )
            ) TO reported-detail.

            zcl_log_registry=>clear_log_tasks( ).

            APPEND VALUE #(
              object_id      = lv_log_object_id
              object_id_type = zcl_log_registry=>gc_detail_type
              action_type    = zcl_log_registry=>gc_action_create
              log_result     = zcl_log_registry=>gc_result_fail
              remarks        =
                |Send email to { lv_param-Recipients } fail: | &&
                |cannot decompress metadata XML. { lx_gzip->get_text( ) } | &&
                |AttachVersionId={ lv_param-AttachVersionId }|
            ) TO lt_logs.

            zcl_log_registry=>write_log_fail( lt_logs ).

            RETURN.

        ENDTRY.


        IF lv_xml_raw IS NOT INITIAL.

          DATA(lv_base64) =
            cl_http_utility=>encode_x_base64(
              unencoded = lv_xml_raw ).

          APPEND VALUE #(
            filename       = |{ ls_detail-service_def_id }_metadata.xml|
            mimetype       = 'application/xml'
            content_base64 = lv_base64
          ) TO lt_attachments.

        ENDIF.

      ENDIF.

    ENDIF.

  ENDIF.


  " ── 5. Send HTML + optional attachment via SendGrid ─────────────
  DATA(ls_send) =
    zcl_email_helper_gp9=>send_via_sendgrid(
      iv_html        = lv_param-HtmlContent
      iv_recipients  = lv_param-Recipients
      iv_subject     = lv_subject
      it_attachments = lt_attachments ).

  " ── 6. Build recipient result ──────────────────────────────────
  DATA lv_recip_detail TYPE string.

  LOOP AT ls_send-recipients
    INTO DATA(ls_recip).

    IF lv_recip_detail IS NOT INITIAL.
      lv_recip_detail =
        lv_recip_detail && ` | `.
    ENDIF.

    lv_recip_detail =
      lv_recip_detail &&
      ls_recip-email &&
      `: ` &&
      ls_recip-status.

    IF ls_recip-response IS NOT INITIAL.

      lv_recip_detail =
        lv_recip_detail &&
        ` - ` &&
        ls_recip-response.

    ENDIF.

  ENDLOOP.

  IF strlen( lv_recip_detail ) > 1000.
    lv_recip_detail =
      lv_recip_detail(997) && `...`.
  ENDIF.


  " ── 7. Synchronous SendGrid failure ────────────────────────────
  IF ls_send-success = abap_false.

    APPEND VALUE #(
      %cid = ls_key-%cid
    ) TO failed-detail.

    APPEND VALUE #(
      %cid = ls_key-%cid
      %msg = new_message_with_text(
               severity = if_abap_behv_message=>severity-error
               text     = ls_send-message )
    ) TO reported-detail.


    zcl_log_registry=>clear_log_tasks( ).

    APPEND VALUE #(
      object_id      = lv_log_object_id
      object_id_type = zcl_log_registry=>gc_detail_type
      action_type    = zcl_log_registry=>gc_action_create
      log_result     = zcl_log_registry=>gc_result_fail
      remarks        =
        |Send email to { lv_param-Recipients } fail: { ls_send-message } | &&
        |({ ls_send-failed_recip })| &&
        COND string(
          WHEN lv_param-AttachVersionId IS NOT INITIAL
          THEN | AttachVersionId={ lv_param-AttachVersionId }|
          ELSE `` )
    ) TO lt_logs.

    zcl_log_registry=>write_log_fail( lt_logs ).

    RETURN.

  ENDIF.


  " ── 8. Success log ─────────────────────────────────────────────
  APPEND VALUE #(
    object_id      = lv_log_object_id
    object_id_type = zcl_log_registry=>gc_detail_type
    action_type    = zcl_log_registry=>gc_action_create
    log_result     = zcl_log_registry=>gc_result_success
    remarks        =
      |Send email to { lv_param-Recipients } successfully.| &&
      COND string(
        WHEN lv_param-AttachVersionId IS NOT INITIAL
        THEN | AttachVersionId={ lv_param-AttachVersionId }|
        ELSE `` )
  ) TO lt_logs.


  zcl_log_registry=>register_log( lt_logs ).


  " ── 9. Action result ────────────────────────────────────────────
  APPEND VALUE #(
    %cid = ls_key-%cid
    %param = VALUE ZI_EMAIL_SEND_RESULT(
      success         = ls_send-success
      message         = ls_send-message
      failedrecip     = ls_send-failed_recip
      recipientdetail = lv_recip_detail )
  ) TO result.

ENDMETHOD.




ENDCLASS.

CLASS lhc_version DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.


    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Version RESULT result.
    METHODS compareVersion FOR MODIFY
      IMPORTING keys FOR ACTION Version~compareVersion RESULT result.

ENDCLASS.

CLASS lhc_version IMPLEMENTATION.

  METHOD get_global_authorizations.
  ENDMETHOD.

  METHOD compareVersion.
      DATA lt_logs TYPE ztlogtask.

      LOOP AT keys INTO DATA(ls_key).

        TRY.
            DATA(ls_diff) = zcl_compare_engine=>compare_versions(
              iv_base_version = ls_key-%param-BaseVrsId
              iv_comp_version = ls_key-%param-CompareVrsId ).

            result = VALUE #( BASE result
              ( %cid   = ls_key-%cid
                %param = ls_diff ) ).

          CATCH zcx_gsu26gp9 INTO DATA(lo_compare_ex).
            APPEND VALUE #( %cid = ls_key-%cid ) TO failed-version.
            APPEND VALUE #(
              %cid = ls_key-%cid
              %msg = new_message_with_text(
                       severity = if_abap_behv_message=>severity-error
                       text     = lo_compare_ex->get_text( ) )
            ) TO reported-version.

            zcl_log_registry=>clear_log_tasks( ).
            APPEND VALUE #(
              object_id      = ls_key-%param-BaseVrsId
              object_id_type = zcl_log_registry=>gc_registry_type
              action_type    = zcl_log_registry=>gc_action_view
              log_result     = zcl_log_registry=>gc_result_fail
              remarks        = |Compare Version { ls_key-%param-BaseVrsId } vs { ls_key-%param-CompareVrsId } fail: { lo_compare_ex->get_text( ) }|
            ) TO lt_logs.
            zcl_log_registry=>write_log_fail( lt_logs ).
        ENDTRY.

      ENDLOOP.
    ENDMETHOD.

ENDCLASS.

CLASS lhc_Registry DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS setDerivedFields FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Registry~setDerivedFields.
    METHODS generateVersion FOR MODIFY
      IMPORTING keys   FOR ACTION Registry~generateVersion
      RESULT    result.
    METHODS validateStructure FOR VALIDATE ON SAVE
      IMPORTING keys FOR Registry~validateStructure.
    METHODS validateNonActiveDupe FOR VALIDATE ON SAVE
      IMPORTING keys FOR Registry~validateNonActiveDupe.
    METHODS validateExists FOR VALIDATE ON SAVE
      IMPORTING keys FOR Registry~validateExists.
    METHODS validatestatus FOR VALIDATE ON SAVE
      IMPORTING keys FOR registry~validatestatus.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR registry RESULT result.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR registry RESULT result.
*    METHODS get_global_features FOR GLOBAL FEATURES
*      IMPORTING REQUEST requested_features FOR registry RESULT result.
    METHODS getpermissions FOR MODIFY
      IMPORTING keys FOR ACTION registry~getpermissions RESULT result.


    TYPES: ty_read_registry     TYPE TABLE FOR READ RESULT zi_registry\\registry,
           tt_registry          TYPE STRUCTURE FOR READ RESULT zi_registry\\registry,
           ty_failed_registry   TYPE STRUCTURE FOR FAILED LATE zi_registry\\registry,
           ty_reported_registry TYPE STRUCTURE FOR REPORTED LATE zi_registry\\registry,
           tt_failed_registry   TYPE TABLE FOR FAILED LATE zi_registry\\registry,
           tt_reported_registry TYPE TABLE FOR REPORTED LATE zi_registry\\registry.

METHODS raise_registry_error
      IMPORTING is_registry   TYPE tt_registry
                iv_fail_cause TYPE if_abap_behv=>t_fail_cause OPTIONAL
                iv_msgno      TYPE symsgno
                iv_msgv1      TYPE symsgv OPTIONAL
                iv_msgv2      TYPE symsgv OPTIONAL
                iv_remarks    TYPE string
      CHANGING  ct_failed     TYPE tt_failed_registry
                ct_reported   TYPE tt_reported_registry
                ct_logs       TYPE ztlogtask.

ENDCLASS.

CLASS lhc_Registry IMPLEMENTATION.

 METHOD setDerivedFields.
    DATA lt_logs TYPE ztlogtask.
    DATA lt_update TYPE TABLE FOR UPDATE zi_registry\\Registry.
    READ ENTITIES OF zi_registry IN LOCAL MODE
      ENTITY Registry
      FIELDS ( GroupName GroupType VersionNo )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_registry).

    DATA lt_v2_keys TYPE zcl_registry_helper=>tt_v2_keys.
    DATA lt_v4_keys TYPE zcl_registry_helper=>tt_v4_keys.

    LOOP AT lt_registry ASSIGNING FIELD-SYMBOL(<ls_registry>).
      CASE <ls_registry>-GroupType.
        WHEN '001'.
          CHECK <ls_registry>-VersionNo IS NOT INITIAL. " structural validation handles the rest
          APPEND VALUE #(
            service_name     = <ls_registry>-GroupName
            service_version = <ls_registry>-VersionNo )
            TO lt_v2_keys.
        WHEN '002'.
          APPEND VALUE #( group_name = <ls_registry>-GroupName )
            TO lt_v4_keys.
      ENDCASE.
    ENDLOOP.

    " ── 2 DB calls total — same pattern as before, just description-scoped now ──
    DATA(lt_v2_meta) = zcl_registry_helper=>fetch_v2_extra( lt_v2_keys ).
    DATA(lt_v4_meta) = zcl_registry_helper=>fetch_v4_extra( lt_v4_keys ).

    LOOP AT lt_registry ASSIGNING <ls_registry>.
      DATA(lv_description) = SWITCH string( <ls_registry>-GroupType
        WHEN '001' THEN VALUE #(
            lt_v2_meta[ group_name   = <ls_registry>-GroupName
                        group_version = <ls_registry>-VersionNo ]-description
            OPTIONAL )
        WHEN '002' THEN VALUE #(
            lt_v4_meta[ group_name = <ls_registry>-GroupName ]-description
            OPTIONAL ) ).

       DATA(lv_namespace) = SWITCH string( <ls_registry>-GroupType
        WHEN '001' THEN VALUE #(
            lt_v2_meta[ group_name   = <ls_registry>-GroupName
                        group_version = <ls_registry>-VersionNo ]-namespace
            OPTIONAL ) ).
      APPEND VALUE #(
         %tky        = <ls_registry>-%tky
         Description = lv_description
         Namespace   = lv_namespace
         Status      = 'P'
        ) TO lt_update.
    ENDLOOP.
    MODIFY ENTITIES OF zi_registry IN LOCAL MODE
  ENTITY Registry
  UPDATE FIELDS ( Description Status Namespace )
  WITH lt_update
  REPORTED DATA(ls_rep_dummy)
  MAPPED DATA(ls_rs)
  FAILED DATA(ls_failed).
    IF ls_failed IS INITIAL.
      LOOP AT lt_registry ASSIGNING <ls_registry>.
        APPEND VALUE zlogtask(
            object_id      = <ls_registry>-GroupId
            object_id_type = zcl_log_registry=>gc_registry_type
            action_type    = zcl_log_registry=>gc_action_create
            log_result     = zcl_log_registry=>gc_result_success
            remarks        = |Register { <ls_registry>-GroupName } Type { <ls_registry>-GroupTypeText } successfully!|
        ) TO lt_logs.
      ENDLOOP.
    ENDIF.
    IF lt_logs IS NOT INITIAL.
      zcl_log_registry=>register_log( lt_logs ).
    ENDIF.
  ENDMETHOD.


  METHOD validateStructure.
    DATA lt_logs TYPE ztlogtask.

    READ ENTITIES OF zi_registry IN LOCAL MODE
      ENTITY Registry
      FIELDS ( GroupName GroupType VersionNo )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_registry).

    LOOP AT lt_registry ASSIGNING FIELD-SYMBOL(<ls_registry>).
      CASE <ls_registry>-GroupType.
        WHEN '001'.
          IF <ls_registry>-VersionNo IS INITIAL.
            raise_registry_error(
              EXPORTING
                is_registry = <ls_registry>
                iv_msgno    = '111'
                iv_msgv1 = CONV symsgv( <ls_registry>-GroupName )
                iv_remarks  = |Register { <ls_registry>-GroupName } fail: VersionNo is required for OData V2 service type 001.|
              CHANGING ct_failed = failed-registry ct_reported = reported-registry ct_logs = lt_logs ).
          ENDIF.

        WHEN '002'.
          " no structural requirement for V4 currently

        WHEN OTHERS.
          raise_registry_error(
            EXPORTING
              is_registry = <ls_registry>
              iv_msgno    = '112'
              iv_msgv1 = CONV symsgv( <ls_registry>-GroupName )
              iv_remarks  = |Register { <ls_registry>-GroupName } fail: unsupported service type { <ls_registry>-GroupType }.|
            CHANGING ct_failed = failed-registry ct_reported = reported-registry ct_logs = lt_logs ).
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.


  METHOD validateNonActiveDupe.
    DATA lt_logs TYPE ztlogtask.

    READ ENTITIES OF zi_registry IN LOCAL MODE
      ENTITY Registry
      FIELDS ( GroupName GroupType VersionNo )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_registry).

    DATA lt_v2_keys TYPE zcl_registry_helper=>tt_v2_keys.
    DATA lt_v4_keys TYPE zcl_registry_helper=>tt_v4_keys.

    LOOP AT lt_registry ASSIGNING FIELD-SYMBOL(<ls_registry>).
      CASE <ls_registry>-GroupType.
        WHEN '001'.
          CHECK <ls_registry>-VersionNo IS NOT INITIAL.
          APPEND VALUE #( service_name = <ls_registry>-GroupName service_version = <ls_registry>-VersionNo ) TO lt_v2_keys.
        WHEN '002'.
          APPEND VALUE #( group_name = <ls_registry>-GroupName ) TO lt_v4_keys.
      ENDCASE.
    ENDLOOP.

    DATA(lt_v2_dupes) = zcl_registry_helper=>check_duplicates_v2( lt_v2_keys ).
    DATA(lt_v4_dupes) = zcl_registry_helper=>check_duplicates_v4( lt_v4_keys ).

    LOOP AT lt_registry ASSIGNING <ls_registry>.
      CASE <ls_registry>-GroupType.
        WHEN '001'.
          CHECK <ls_registry>-VersionNo IS NOT INITIAL.
          CHECK zcl_registry_helper=>is_v2_found(
                  iv_service_name = <ls_registry>-GroupName
                  iv_version_no   = <ls_registry>-VersionNo
                  it_hits         = lt_v2_dupes ) = abap_true.

          raise_registry_error(
            EXPORTING
              is_registry = <ls_registry>
              iv_msgno    = '113'
              iv_msgv1 = CONV symsgv( <ls_registry>-GroupName )
              iv_msgv2 = CONV symsgv( <ls_registry>-VersionNo )
              iv_remarks  = |Register { <ls_registry>-GroupName } fail: OData V2 version { <ls_registry>-VersionNo } already exists with a non-active status.|
            CHANGING ct_failed = failed-registry ct_reported = reported-registry ct_logs = lt_logs ).

        WHEN '002'.
          CHECK zcl_registry_helper=>is_v4_found(
                  iv_service_name = <ls_registry>-GroupName
                  it_hits         = lt_v4_dupes ) = abap_true.

            raise_registry_error(
            EXPORTING
              is_registry = <ls_registry>
              iv_msgno    = '114'
              iv_msgv1 = CONV symsgv( <ls_registry>-GroupName )
              iv_remarks  = |Register { <ls_registry>-GroupName } fail: OData V4 group already exists with a non-active status.|
            CHANGING ct_failed = failed-registry ct_reported = reported-registry ct_logs = lt_logs ).
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.


  METHOD validateExists.
    DATA lt_logs TYPE ztlogtask.

    READ ENTITIES OF zi_registry IN LOCAL MODE
      ENTITY Registry
      FIELDS ( GroupName GroupType VersionNo )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_registry).

    DATA lt_v2_keys TYPE zcl_registry_helper=>tt_v2_keys.
    DATA lt_v4_keys TYPE zcl_registry_helper=>tt_v4_keys.

    LOOP AT lt_registry ASSIGNING FIELD-SYMBOL(<ls_registry>).
      CASE <ls_registry>-GroupType.
        WHEN '001'.
          CHECK <ls_registry>-VersionNo IS NOT INITIAL.
          APPEND VALUE #( service_name = <ls_registry>-GroupName service_version = <ls_registry>-VersionNo ) TO lt_v2_keys.
        WHEN '002'.
          APPEND VALUE #( group_name = <ls_registry>-GroupName ) TO lt_v4_keys.
      ENDCASE.
    ENDLOOP.

    DATA(lt_v2_hits) = zcl_registry_helper=>fetch_existing_v2( lt_v2_keys ).
    DATA(lt_v4_hits) = zcl_registry_helper=>fetch_existing_v4( lt_v4_keys ).

    LOOP AT lt_registry ASSIGNING <ls_registry>.
      CASE <ls_registry>-GroupType.
        WHEN '001'.
          CHECK <ls_registry>-VersionNo IS NOT INITIAL.
          CHECK zcl_registry_helper=>is_v2_found(
                  iv_service_name = <ls_registry>-GroupName
                  iv_version_no   = <ls_registry>-VersionNo
                  it_hits         = lt_v2_hits ) = abap_false.

         raise_registry_error(
            EXPORTING
              is_registry = <ls_registry>
              iv_msgno    = '115'
              iv_msgv1 = CONV symsgv( <ls_registry>-GroupName )
              iv_msgv2 = CONV symsgv( <ls_registry>-VersionNo )
              iv_remarks  = |Register { <ls_registry>-GroupName } fail: 404 OData V2 object version { <ls_registry>-VersionNo } not found in /IWFND/I_MED_SRH.|
            CHANGING ct_failed = failed-registry ct_reported = reported-registry ct_logs = lt_logs ).

        WHEN '002'.
          CHECK zcl_registry_helper=>is_v4_found(
                  iv_service_name = <ls_registry>-GroupName
                  it_hits         = lt_v4_hits ) = abap_false.

           raise_registry_error(
            EXPORTING
              is_registry   = <ls_registry>
              iv_fail_cause = if_abap_behv=>cause-not_found
              iv_msgno      = '116'
              iv_msgv1 = CONV symsgv( <ls_registry>-GroupName )
              iv_remarks    = |Register { <ls_registry>-GroupName } fail: 404 OData V4 group not found in /IWFND/C_V4_MSGR.|
            CHANGING ct_failed = failed-registry ct_reported = reported-registry ct_logs = lt_logs ).
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.



  METHOD raise_registry_error.
    APPEND VALUE #(
      %tky        = is_registry-%tky
      %fail-cause = COND #( WHEN iv_fail_cause IS INITIAL
                             THEN if_abap_behv=>cause-not_found
                             ELSE iv_fail_cause ) )
      TO ct_failed.

    DATA(ls_reported) = VALUE ty_reported_registry(
      %tky = is_registry-%tky
      %msg = new_message(
               id       = 'ZMG_GSU26GSP09'
               number   = iv_msgno
               v1       = iv_msgv1
               v2       = iv_msgv2
               severity = if_abap_behv_message=>severity-error ) ).
    APPEND ls_reported TO ct_reported.

    zcl_log_registry=>clear_log_tasks( ).
    APPEND VALUE #(
      object_id      = is_registry-GroupId
      object_id_type = zcl_log_registry=>gc_registry_type
      action_type    = zcl_log_registry=>gc_action_create
      log_result     = zcl_log_registry=>gc_result_fail
      remarks        = iv_remarks
    ) TO ct_logs.
    zcl_log_registry=>write_log_fail( ct_logs ).
  ENDMETHOD.

  METHOD generateversion.
    DATA lt_logs TYPE ztlogtask.

    TRY.

        DATA(ls_result) = NEW zcl_version_generator( )->generate( it_keys = keys iv_auto = abap_false ).

      CATCH zcx_gsu26gp9 INTO DATA(lo_application_ex).
        LOOP AT keys INTO DATA(key).
          APPEND VALUE #(
            %tky = key-%tky
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = lo_application_ex->get_text( ) )
          ) TO reported-registry.
          APPEND VALUE #(
            %tky = key-%tky )
            TO failed-registry.
          APPEND  VALUE #( object_id    = key-GroupId
              object_id_type  = zcl_log_registry=>gc_registry_type
              action_type = zcl_log_registry=>gc_action_create
              log_result  = zcl_log_registry=>gc_result_fail
            remarks = |Create Version for { key-GroupId } fail { lo_application_ex->get_text( ) }| ) TO lt_logs.
        ENDLOOP.

        " ── Fail log: drop any buffered success entries for these keys first. ──
        zcl_log_registry=>clear_log_tasks( ).
        zcl_log_registry=>write_log_fail( lt_logs ).

        RETURN.

    ENDTRY.
    READ ENTITIES OF zi_registry IN LOCAL MODE
    ENTITY Version
    ALL FIELDS
    WITH CORRESPONDING #( ls_result-mapped-version )
    RESULT DATA(lt_version_rs)
    FAILED DATA(lt_failed_s).


    LOOP AT lt_version_rs ASSIGNING FIELD-SYMBOL(<ls_version_rs>).
      DATA(ls_key) = keys[ sy-tabix ].
      DATA(ls_log) = VALUE zlogtask(
              object_id    = <ls_version_rs>-GroupId
              object_id_type  = zcl_log_registry=>gc_registry_type
              action_type = zcl_log_registry=>gc_action_create
              log_result = zcl_log_registry=>gc_result_success
              remarks     = |Create Version for service { <ls_version_rs>-GroupId } Version NO: { <ls_version_rs>-VersionId } successfully!|
          ).
      APPEND ls_log TO lt_logs.
      APPEND VALUE #(
        %tky   = ls_key-%tky
        %param = VALUE #(
          VersionId     = <ls_version_rs>-VersionId
          GroupId       = <ls_version_rs>-GroupId
          VersionNo     = <ls_version_rs>-VersionNo
          GroupHash     = <ls_version_rs>-GroupHash
          Status        = <ls_version_rs>-Status
          CreatedBy     = <ls_version_rs>-CreatedBy
          CreatedAt     = <ls_version_rs>-CreatedAt
          TriggerType   = <ls_version_rs>-TriggerType
          LatestVersion = <ls_version_rs>-LatestVersion
        )
      ) TO result.
    ENDLOOP.
    LOOP AT ls_result-mapped-detail INTO DATA(ls_new_detail).
      APPEND VALUE #(
        object_id   = ls_new_detail-DetailId
         object_id_type  = zcl_log_registry=>gc_detail_type
        action_type = zcl_log_registry=>gc_action_create
        log_result  = zcl_log_registry=>gc_result_success
        remarks     = |Generate Detail { ls_new_detail-DetailId } successfully!|
      ) TO lt_logs.

    ENDLOOP.
    " ── Success log: buffered only, flushed later by save_modified. ──
    zcl_log_registry=>register_log( lt_logs ).

  ENDMETHOD.

  METHOD validateStatus.
    DATA lt_logs TYPE ztlogtask.
    READ ENTITIES OF zi_registry IN LOCAL MODE
  ENTITY Registry
  FIELDS ( GroupId Status )
  WITH CORRESPONDING #( keys )
  RESULT DATA(lt_registry).

    LOOP AT lt_registry ASSIGNING FIELD-SYMBOL(<ls_registry>).

      TRY.

          lt_logs = zcl_registry_helper=>check_transition(
            iv_group_id = <ls_registry>-GroupId
            iv_new_status  = <ls_registry>-Status
            ).

        CATCH zcx_gsu26gp9 INTO DATA(lo_application_ex).

          APPEND VALUE #(
            %tky = <ls_registry>-%tky
          ) TO failed-registry.

          APPEND VALUE #(
            %tky = <ls_registry>-%tky
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = lo_application_ex->get_text( ) )
          ) TO reported-registry.
          APPEND  VALUE #( object_id    = <ls_registry>-GroupId
                object_id_type  = zcl_log_registry=>gc_registry_type
                action_type = zcl_log_registry=>gc_action_update
                log_result  = zcl_log_registry=>gc_result_fail
              remarks = |Update Status for {  <ls_registry>-GroupId } fail: { lo_application_ex->get_text( ) }| ) TO lt_logs.
          zcl_log_registry=>clear_log_tasks( ).
          zcl_log_registry=>write_log_fail( lt_logs ).
      ENDTRY.

    ENDLOOP.
    " ── Success log: buffered only, flushed later by save_modified. ──
    IF lt_logs IS NOT INITIAL.
      zcl_log_registry=>register_log( lt_logs ).
    ENDIF.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zi_registry IN LOCAL MODE
    ENTITY Registry
    FIELDS ( GroupId Status )
    WITH CORRESPONDING #( keys )
    RESULT DATA(lt_registry).

    result = VALUE #( FOR ls_registry IN lt_registry
                       ( %tky = ls_registry-%tky
                        %features-%action-generateVersion = COND #( WHEN ls_registry-Status = 'P'
                                                                    THEN if_abap_behv=>fc-o-enabled
                                                                    ELSE if_abap_behv=>fc-o-disabled ) )
                     ).
  ENDMETHOD.

  METHOD get_global_authorizations.

      IF requested_authorizations-%create = if_abap_behv=>mk-on.
      AUTHORITY-CHECK OBJECT 'Z_REGISTRY'
        ID 'ACTVT' FIELD '01'.
      result-%create = COND #( WHEN sy-subrc = 0
                                THEN if_abap_behv=>auth-allowed
                                ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.

    " Check UPDATE
    IF requested_authorizations-%update = if_abap_behv=>mk-on.
      AUTHORITY-CHECK OBJECT 'Z_REGISTRY'
        ID 'ACTVT' FIELD '02'.
      result-%update = COND #( WHEN sy-subrc = 0
                                THEN if_abap_behv=>auth-allowed
                                ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.

    " Check a custom action, e.g. generateVersion
    IF requested_authorizations-%action-generateVersion = if_abap_behv=>mk-on.
      AUTHORITY-CHECK OBJECT 'Z_REGISTRY'
        ID 'ACTVT' FIELD '16' ID 'ZGP9ACTION' FIELD 'GEN_VRS'.
      result-%action-generateVersion = COND #( WHEN sy-subrc = 0
                                                 THEN if_abap_behv=>auth-allowed
                                                 ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.

  ENDMETHOD.

*  METHOD get_global_features.
*      AUTHORITY-CHECK OBJECT 'Z_REGISTRY'
*            ID 'ACTVT' FIELD '02' ID 'ACTVT' FIELD '01'.
*            result-%create = COND #( WHEN sy-subrc = 0
*                             THEN if_abap_behv=>auth-allowed
*                             ELSE if_abap_behv=>auth-unauthorized ).
*             result-%update = COND #( WHEN sy-subrc = 0
*             THEN if_abap_behv=>auth-allowed
*             ELSE if_abap_behv=>auth-unauthorized ).
*  ENDMETHOD.

  METHOD getPermissions.
      DATA(lt_permission) = zcl_permission_service=>get_permissions( ).

      result = VALUE #(
          FOR ls_permission IN lt_permission
          (
            %cid = keys[ 1 ]-%cid
            %param-Permission = ls_permission-permission
          )
      ).
  ENDMETHOD.

  ENDCLASS.
