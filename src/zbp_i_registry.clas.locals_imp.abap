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


ENDCLASS.

CLASS lhc_detail IMPLEMENTATION.

*  METHOD get_instance_authorizations.
*  ENDMETHOD.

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
          DATA(lv_metadata_xml) = zcl_gzip_helper=>gzip_to_xml( iv_gzip = <ls_detail>-metadataxml ).
          APPEND VALUE #(
                          %cid   = <ls_req_key>-%cid
                         %param = VALUE #(
                             DetailId    = <ls_detail>-DetailId
                             MetadataXml = lv_metadata_xml
                      ) ) TO result.
        CATCH zcx_gsu26gp9.
          APPEND VALUE #( %cid = <ls_req_key>-%cid ) TO failed-registry.

          zcl_log_registry=>clear_log_tasks( ).
          APPEND VALUE #(
            object_id      = <ls_detail>-DetailId
            object_id_type = zcl_log_registry=>gc_detail_type
            action_type    = zcl_log_registry=>gc_action_view
            log_result     = zcl_log_registry=>gc_result_fail
            remarks        = |GET Detail { <ls_detail>-DetailId } fail|
          ) TO lt_logs.
          zcl_log_registry=>write_log_fail( lt_logs ).
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_global_authorizations.
  ENDMETHOD.

  METHOD getNodeTree.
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
          DATA(lv_metadata_xml) = zcl_gzip_helper=>gzip_to_xml( iv_gzip = <ls_detail>-metadataxml ).
          DATA(node_tree) = zcl_node_parser=>parse(
                              iv_xml           = lv_metadata_xml
                              iv_detail_id = <ls_detail>-DetailId
                            ).

          APPEND VALUE #(
                         %cid   = <ls_req_key>-%cid
                         %param = VALUE #(
                            nodetree = node_tree-nodes
                      ) ) TO result.
        CATCH zcx_gsu26gp9.
        APPEND VALUE #(
                 %cid   = <ls_req_key>-%cid )
                TO failed-registry.

              " ── Fail log: a buffered success entry for this key (if any
              "    was registered upstream) must not survive a failed action,
              " ── so the whole buffer is dropped before writing the fail log. ──
              zcl_log_registry=>clear_log_tasks( ).
              APPEND VALUE #(
                object_id    = <ls_detail>-DetailId
                object_id_type = zcl_log_registry=>gc_detail_type
                action_type = zcl_log_registry=>gc_action_view
                log_result  = zcl_log_registry=>gc_result_fail
                remarks     = |Parse metadata failed |
              ) TO lt_logs.
              zcl_log_registry=>write_log_fail( lt_logs ).
      ENDTRY.



    ENDLOOP.
  ENDMETHOD.

  METHOD compareNodeTree.
    DATA lt_logs TYPE ztlogtask.
   DATA lt_base_keys TYPE TABLE FOR READ IMPORT zi_registry\\Detail.
    LOOP AT keys INTO DATA(ls_base_key).
      APPEND VALUE #( DetailId = ls_base_key-%param-base_detail_id ) TO lt_base_keys.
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
      APPEND VALUE #( DetailId = ls_compare_key-%param-compare_detail_id ) TO lt_compare_keys.
    ENDLOOP.

    READ ENTITIES OF zi_registry IN LOCAL MODE
      ENTITY Detail
      FIELDS ( DetailId GroupId ServiceDefId MetadataXml )
      WITH lt_compare_keys
      RESULT DATA(lt_compare_detail).

    LOOP AT keys INTO DATA(ls_key).

      DATA(lv_base_detail_id) = ls_key-%param-base_detail_id.
      DATA(lv_compare_detail_id) = ls_key-%param-compare_detail_id.
      ASSIGN lt_base_detail[ KEY entity COMPONENTS DetailId = lv_base_detail_id ] TO FIELD-SYMBOL(<ls_base>).
      IF sy-subrc <> 0.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-detail.
        APPEND VALUE #(
          %cid = ls_key-%cid
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-error
                   text     = 'Base Detail not found.' )
        ) TO reported-detail.
        CONTINUE.
      ENDIF.

      ASSIGN lt_compare_detail[ KEY entity COMPONENTS DetailId = lv_compare_detail_id ] TO FIELD-SYMBOL(<ls_compare>).
      IF sy-subrc <> 0.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-detail.
        APPEND VALUE #(
          %cid = ls_key-%cid
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-error
                   text     = |Compare Detail { lv_compare_detail_id } not found.| )
        ) TO reported-detail.

        zcl_log_registry=>clear_log_tasks( ).
        APPEND VALUE #(
          object_id      = <ls_base>-DetailId
          object_id_type = zcl_log_registry=>gc_detail_type
          action_type    = zcl_log_registry=>gc_action_view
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
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-error
                   text     = 'Both Details must share the same GroupId and ServiceDefId to be compared.' )
        ) TO reported-detail.

        zcl_log_registry=>clear_log_tasks( ).
        APPEND VALUE #(
          object_id      = <ls_base>-DetailId
          object_id_type = zcl_log_registry=>gc_detail_type
          action_type    = zcl_log_registry=>gc_action_view
          log_result     = zcl_log_registry=>gc_result_fail
          remarks        = |Compare Detail { <ls_base>-DetailId } fail: GroupId/ServiceDefId mismatch with { <ls_compare>-DetailId }|
        ) TO lt_logs.
        zcl_log_registry=>write_log_fail( lt_logs ).
        CONTINUE.
      ENDIF.

      " ── STEP 4: decode both metadata XMLs — same logic as getParseMetadata ──
      TRY.
          DATA(lv_base_xml)    = zcl_gzip_helper=>gzip_to_xml( iv_gzip = <ls_base>-metadataxml ).
          DATA(lv_compare_xml) = zcl_gzip_helper=>gzip_to_xml( iv_gzip = <ls_compare>-metadataxml ).

        CATCH zcx_gsu26gp9 INTO DATA(lo_decode_ex).
          APPEND VALUE #( %cid = ls_key-%cid ) TO failed-detail.
          APPEND VALUE #(
            %cid = ls_key-%cid
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = lo_decode_ex->mv_detail )
          ) TO reported-detail.

          zcl_log_registry=>clear_log_tasks( ).
          APPEND VALUE #(
            object_id      = <ls_base>-DetailId
            object_id_type = zcl_log_registry=>gc_detail_type
            action_type    = zcl_log_registry=>gc_action_view
            log_result     = zcl_log_registry=>gc_result_fail
            remarks        = |Compare Detail { <ls_base>-DetailId } fail: metadata decode error: { lo_decode_ex->mv_detail }|
          ) TO lt_logs.
          zcl_log_registry=>write_log_fail( lt_logs ).
          CONTINUE.
      ENDTRY.


      " ── STEP 5: Parse node ──
      TRY.
        DATA(lt_node_tree_base) = zcl_node_parser=>parse(

                              iv_xml           = lv_base_xml

                              iv_detail_id = <ls_base>-DetailId

                            ).
        DATA(lt_node_tree_compare) = zcl_node_parser=>parse(

                              iv_xml           = lv_compare_xml

                              iv_detail_id = <ls_compare>-DetailId

                            ).
      CATCH zcx_gsu26gp9.
       APPEND VALUE #( %cid = ls_key-%cid ) TO failed-detail.
          APPEND VALUE #(
            %cid = ls_key-%cid
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = lo_decode_ex->mv_detail )
          ) TO reported-detail.

          zcl_log_registry=>clear_log_tasks( ).
          APPEND VALUE #(
            object_id      = <ls_base>-DetailId
            object_id_type = zcl_log_registry=>gc_detail_type
            action_type    = zcl_log_registry=>gc_action_view
            log_result     = zcl_log_registry=>gc_result_fail
            remarks        = |Compare Detail { <ls_base>-DetailId } fail: parsenode error: { lo_decode_ex->mv_detail }|
          ) TO lt_logs.
          zcl_log_registry=>write_log_fail( lt_logs ).
          CONTINUE.
      ENDTRY.
       "STEP 6: Compare
       TRY.
       DATA(lo_comparator) = NEW zcl_node_tree_comparator( ).
        DATA(ls_result)      = lo_comparator->compare(
          it_old_nodes = lt_node_tree_base-nodes
          it_new_nodes = lt_node_tree_compare-nodes
        ).
       CATCH zcx_gsu26gp9.
       APPEND VALUE #( %cid = ls_key-%cid ) TO failed-detail.
          APPEND VALUE #(
            %cid = ls_key-%cid
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = lo_decode_ex->mv_detail )
          ) TO reported-detail.

          zcl_log_registry=>clear_log_tasks( ).
          APPEND VALUE #(
            object_id      = <ls_base>-DetailId
            object_id_type = zcl_log_registry=>gc_detail_type
            action_type    = zcl_log_registry=>gc_action_view
            log_result     = zcl_log_registry=>gc_result_fail
            remarks        = |Compare Detail { <ls_base>-DetailId } fail: compare  error: { lo_decode_ex->mv_detail }|
          ) TO lt_logs.
          zcl_log_registry=>write_log_fail( lt_logs ).
          CONTINUE.
       ENDTRY.

      APPEND VALUE #(
        %cid   = ls_key-%cid
        %param = ls_result
      ) TO result.

      " ── STEP 8: success log ──
      zcl_log_registry=>clear_log_tasks( ).
      APPEND VALUE #(
        object_id      = <ls_base>-DetailId
        object_id_type = zcl_log_registry=>gc_detail_type
        action_type    = zcl_log_registry=>gc_action_view
        log_result     = zcl_log_registry=>gc_result_success
        remarks        = |Compare Detail { <ls_base>-DetailId } vs { <ls_compare>-DetailId } success: | &&
                          |{ lines( ls_result-nodediff ) } node diff(s) found|
      ) TO lt_logs.
      zcl_log_registry=>register_log( lt_logs ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lhc_version DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.


    METHODS generateDetail FOR MODIFY
      IMPORTING keys FOR ACTION Version~generateDetail RESULT result.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Version RESULT result.
    METHODS compareVersion FOR MODIFY
      IMPORTING keys FOR ACTION Version~compareVersion RESULT result.

ENDCLASS.

CLASS lhc_version IMPLEMENTATION.

  METHOD generateDetail.
    DATA: lv_version_no TYPE numc4.
    DATA lt_logs TYPE ztlogtask.

    READ ENTITIES OF zi_registry IN LOCAL MODE
        ENTITY Registry
        ALL FIELDS
        WITH CORRESPONDING #( keys )
        RESULT DATA(lt_registry)
        FAILED DATA(lt_registry_f)
        REPORTED DATA(lt_registry_r).
    READ ENTITIES OF zi_registry IN LOCAL MODE
        ENTITY Registry BY \_Version
        FIELDS ( VersionNo LatestVersion GroupHash Status GroupId )
        WITH CORRESPONDING #( keys )
        RESULT DATA(lt_version).

    DELETE lt_version WHERE LatestVersion <> abap_true.
    DATA(lv_initial_version) = xsdbool( lt_version IS INITIAL ).

    "get metadata V2
    ASSIGN lt_registry[ 1 ] TO FIELD-SYMBOL(<ls_registry>).
    CASE <ls_registry>-GroupType.
      WHEN '001'.
        " STEP 1: get metadata V2
        TRY.
            DATA(lv_metadata_v2) = zcl_gp9_metadata_provider=>fetch_metadata_xml_v2( iv_service_name = lt_registry[ 1 ]-groupname
                                                                  iv_version   = lt_registry[ 1 ]-versionno ).
            " STEP 2 : generate hash
            DATA(lv_service_hash) = zcl_gp9_metadata_provider=>calculate_hash(
                                      iv_metadata  = lv_metadata_v2
                                      iv_group_name = <ls_registry>-GroupName
                                    ).

            DATA(lv_metadata_base64) = zcl_base64_helper=>xml_to_base64( iv_xml =  lv_metadata_v2 ).
            zcl_xml_parser=>parse_metadata(
              EXPORTING
                iv_xml    = lv_metadata_v2
              RECEIVING
                rs_result = DATA(ls_overall_stat)
            ).

            MODIFY ENTITIES OF zi_registry IN LOCAL MODE
            ENTITY Version
            CREATE BY \_Detail
            FIELDS ( ServiceDefId ServiceHash MetadataXml )
            WITH VALUE #(
              (
                %tky = lt_version[ 1 ]-%tky

                 %target = VALUE #(
                  (
                     %cid = 'DET1'
                    ServiceDefId =  lt_registry[ 1 ]-GroupName
                    ServiceHash  = lv_service_hash
                    MetadataXml  = lv_metadata_base64
                  )
                )
              )
            )
            MAPPED DATA(ls_mapped)
            FAILED DATA(ls_failed)
            REPORTED DATA(ls_reported).

            IF ls_failed IS NOT INITIAL.
              APPEND VALUE #(
           %tky = lt_registry[ 1 ]-%tky
           %msg = new_message_with_text(
                                     severity = if_abap_behv_message=>severity-error
                                     text     = 'Generate Detail fail' )
         ) TO reported-registry.
              APPEND VALUE #(
                %tky = lt_registry[ 1 ]-%tky )
                TO failed-registry.

              " ── Fail log: a buffered success entry for this key (if any
              "    was registered upstream) must not survive a failed action,
              " ── so the whole buffer is dropped before writing the fail log. ──
              zcl_log_registry=>clear_log_tasks( ).
              APPEND VALUE #(
                object_id    = lt_version[ 1 ]-VersionId
                object_id_type = zcl_log_registry=>gc_version_type
                action_type = zcl_log_registry=>gc_action_create_version
                log_result  = zcl_log_registry=>gc_result_fail
                remarks     = |Generate Detail for group { <ls_registry>-GroupName } version { lt_version[ 1 ]-VersionNo } fail|
              ) TO lt_logs.
              zcl_log_registry=>write_log_fail( lt_logs ).

              RETURN.

            ENDIF.
          CATCH zcx_gsu26gp9 INTO DATA(lo_application_ex).
            APPEND VALUE #(
             %tky = lt_registry[ 1 ]-%tky
             %msg = new_message_with_text(
                      severity = if_abap_behv_message=>severity-error
                      text     = lo_application_ex->mv_detail )
           ) TO reported-registry.
            APPEND VALUE #(
              %tky = lt_registry[ 1 ]-%tky )
         TO failed-registry.

            " ── Fail log: same reasoning as above — drop any buffered
            " ── success entry, then persist the failure immediately. ──
            zcl_log_registry=>clear_log_tasks( ).
            APPEND VALUE #(
              object_id    = lt_version[ 1 ]-VersionId
              object_id_type  = zcl_log_registry=>gc_version_type
              action_type = zcl_log_registry=>gc_action_create_version
              log_result  = zcl_log_registry=>gc_result_fail
              remarks     = |Generate Detail for group { <ls_registry>-GroupName } fail: { lo_application_ex->mv_detail }|
            ) TO lt_logs.
            zcl_log_registry=>write_log_fail( lt_logs ).

            RETURN.

        ENDTRY.
    ENDCASE.

    READ ENTITIES OF zi_registry IN LOCAL MODE
     ENTITY Version
     BY \_Detail
     ALL FIELDS
     WITH VALUE #( ( %tky = lt_version[ 1 ]-%tky ) )
     RESULT DATA(lt_detail_rs).

    LOOP AT lt_detail_rs ASSIGNING FIELD-SYMBOL(<ls_detail_rs>).
      APPEND VALUE #(
        %tky   = lt_version[ 1 ]-%tky
        %param = VALUE #(
           VersionId     = <ls_detail_rs>-VersionId
           GroupId       = <ls_detail_rs>-GroupId
           ServiceDefId =  <ls_detail_rs>-ServiceDefId
           ServiceHash  = <ls_detail_rs>-ServiceHash
           MetadataXml  = <ls_detail_rs>-metadataXml
     ) ) TO result.

      " ── Success log: buffered only, flushed later by save_modified. ──
      APPEND VALUE #(
        object_id    = <ls_detail_rs>-DetailId
        object_id_type  = zcl_log_registry=>gc_detail_type
        action_type = zcl_log_registry=>gc_action_create_version
        log_result  = zcl_log_registry=>gc_result_success
        remarks     = |Generate Detail for group { <ls_registry>-GroupName } version { lt_version[ 1 ]-VersionNo } successfully!|
      ) TO lt_logs.
    ENDLOOP.

    zcl_log_registry=>register_log( lt_logs ).

  ENDMETHOD.



  METHOD get_global_authorizations.
  ENDMETHOD.

  METHOD compareVersion.
     LOOP AT keys INTO DATA(ls_key).

      DATA(ls_diff) = zcl_vrs_diff_service=>compare(
        iv_base_version = ls_key-%param-base_vrs_id
        iv_comp_version = ls_key-%param-compare_vrs_id ).

      result = VALUE #( BASE result
        ( %cid   = ls_key-%cid
          %param = ls_diff ) ).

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
    METHODS get_global_features FOR GLOBAL FEATURES
      IMPORTING REQUEST requested_features FOR registry RESULT result.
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
                iv_msg_text   TYPE string
                iv_remarks    TYPE string
                it_elements   TYPE string_table OPTIONAL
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
            object_name     = <ls_registry>-GroupName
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
            lt_v2_meta[ object_name   = <ls_registry>-GroupName
                        group_version = <ls_registry>-VersionNo ]-description
            OPTIONAL )
        WHEN '002' THEN VALUE #(
            lt_v4_meta[ group_name = <ls_registry>-GroupName ]-description
            OPTIONAL ) ).

      APPEND VALUE #(
         %tky        = <ls_registry>-%tky
         Description = lv_description
         Status      = 'P'
        ) TO lt_update.
    ENDLOOP.
    MODIFY ENTITIES OF zi_registry IN LOCAL MODE
  ENTITY Registry
  UPDATE FIELDS ( Description Status )
  WITH lt_update
  REPORTED DATA(ls_rep_dummy)
  MAPPED DATA(ls_rs)
  FAILED DATA(ls_failed).
    IF ls_failed IS INITIAL.
      LOOP AT lt_registry ASSIGNING <ls_registry>.
        APPEND VALUE zlogtask(
            object_id      = <ls_registry>-GroupId
            object_id_type = zcl_log_registry=>gc_registry_type
            action_type    = zcl_log_registry=>gc_action_register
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
              iv_msg_text = 'VersionNo is required for OData V2 service type 001.'
              iv_remarks  = |Register { <ls_registry>-GroupName } fail: VersionNo is required for OData V2 service type 001.|
              it_elements = VALUE #( ( `VersionNo` ) )
              CHANGING  ct_failed = failed-registry ct_reported = reported-registry ct_logs = lt_logs ).
          ENDIF.

        WHEN '002'.
          " no structural requirement for V4 currently

        WHEN OTHERS.
          raise_registry_error(
            EXPORTING
            is_registry = <ls_registry>
            iv_msg_text = |Unsupported service type { <ls_registry>-GroupType }. Use 001 for OData V2 or 002 for OData V4.|
            iv_remarks  = |Register { <ls_registry>-GroupName } fail: unsupported service type { <ls_registry>-GroupType }.|
            it_elements = VALUE #( ( `GroupType` ) )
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
          APPEND VALUE #( object_name = <ls_registry>-GroupName service_version = <ls_registry>-VersionNo ) TO lt_v2_keys.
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
            iv_msg_text = |OData V2 service { <ls_registry>-GroupName } version { <ls_registry>-VersionNo } already exists with a non-active status.|
            iv_remarks  = |Register { <ls_registry>-GroupName } fail: OData V2 version { <ls_registry>-VersionNo } already exists with a non-active status.|
            it_elements = VALUE #( ( `GroupName` ) ( `VersionNo` ) )
            CHANGING ct_failed = failed-registry ct_reported = reported-registry ct_logs = lt_logs ).

        WHEN '002'.
          CHECK zcl_registry_helper=>is_v4_found(
                  iv_service_name = <ls_registry>-GroupName
                  it_hits         = lt_v4_dupes ) = abap_true.

          raise_registry_error(
          EXPORTING
            is_registry = <ls_registry>
            iv_msg_text = |OData V4 group ID { <ls_registry>-GroupName } already exists with a non-active status.|
            iv_remarks  = |Register { <ls_registry>-GroupName } fail: OData V4 group already exists with a non-active status.|
            it_elements = VALUE #( ( `GroupName` ) )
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
          APPEND VALUE #( object_name = <ls_registry>-GroupName service_version = <ls_registry>-VersionNo ) TO lt_v2_keys.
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
            iv_msg_text = |404: OData V2 object { <ls_registry>-GroupName } version { <ls_registry>-VersionNo } was not found in /IWFND/I_MED_SRH.|
            iv_remarks  = |Register { <ls_registry>-GroupName } fail: 404 OData V2 object version { <ls_registry>-VersionNo } not found in /IWFND/I_MED_SRH.|
            it_elements = VALUE #( ( `GroupName` ) ( `VersionNo` ) )
            CHANGING ct_failed = failed-registry ct_reported = reported-registry ct_logs = lt_logs ).

        WHEN '002'.
          CHECK zcl_registry_helper=>is_v4_found(
                  iv_service_name = <ls_registry>-GroupName
                  it_hits         = lt_v4_hits ) = abap_false.

          raise_registry_error(
          EXPORTING
            is_registry = <ls_registry>
            iv_fail_cause = if_abap_behv=>cause-not_found
            iv_msg_text = |404: OData V4 group ID { <ls_registry>-GroupName } was not found in /IWFND/C_V4_MSGR.|
            iv_remarks  = |Register { <ls_registry>-GroupName } fail: 404 OData V4 group not found in /IWFND/C_V4_MSGR.|
            it_elements = VALUE #( ( `GroupName` ) )
            CHANGING ct_failed = failed-registry ct_reported = reported-registry ct_logs = lt_logs ).
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.



  METHOD raise_registry_error.
    APPEND VALUE #(
      %tky        = is_registry-%tky
      %fail-cause = COND #( WHEN iv_fail_cause IS INITIAL
                             THEN if_abap_behv=>cause-not_found
                             ELSE if_abap_behv=>cause-unspecific ) )
      TO ct_failed.

    DATA(ls_reported) = VALUE ty_reported_registry(
      %tky = is_registry-%tky
      %msg = new_message_with_text(
               severity = if_abap_behv_message=>severity-error
               text     = iv_msg_text ) ).
    APPEND ls_reported TO ct_reported.

    zcl_log_registry=>clear_log_tasks( ).
    APPEND VALUE #(
      object_id      = is_registry-GroupId
      object_id_type = zcl_log_registry=>gc_registry_type
      action_type    = zcl_log_registry=>gc_action_register
      log_result     = zcl_log_registry=>gc_result_fail
      remarks        = iv_remarks
    ) TO ct_logs.
    zcl_log_registry=>write_log_fail( ct_logs ).
  ENDMETHOD.

  METHOD generateversion.
    DATA lt_logs TYPE ztlogtask.

    TRY.

        DATA(ls_result) = NEW zcl_version_generator( )->generate( it_keys = keys ).

      CATCH zcx_gsu26gp9 INTO DATA(lo_application_ex).
        LOOP AT keys INTO DATA(key).
          APPEND VALUE #(
            %tky = key-%tky
            %msg = new_message_with_text(
                     severity = if_abap_behv_message=>severity-error
                     text     = lo_application_ex->mv_detail )
          ) TO reported-registry.
          APPEND VALUE #(
            %tky = key-%tky )
            TO failed-registry.
          APPEND  VALUE #( object_id    = key-GroupId
              object_id_type  = zcl_log_registry=>gc_registry_type
              action_type = zcl_log_registry=>gc_action_create_version
              log_result  = zcl_log_registry=>gc_result_fail
            remarks = |Create Version for { key-GroupId } fail: { lo_application_ex->mv_detail }| ) TO lt_logs.
        ENDLOOP.

        " ── Fail log: drop any buffered success entries for these keys first. ──
        zcl_log_registry=>clear_log_tasks( ).
        zcl_log_registry=>write_log_fail( lt_logs ).

        IF sy-subrc <> 0.

*       MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
*         WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
        ENDIF.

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
              action_type = zcl_log_registry=>gc_action_create_version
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
        action_type = zcl_log_registry=>gc_action_create_version
        log_result  = zcl_log_registry=>gc_result_success
        remarks     = |Generate Detail { ls_new_detail-DetailId } successfully!|
      ) TO lt_logs.

    ENDLOOP.
    " ── Success log: buffered only, flushed later by save_modified. ──
    zcl_log_registry=>register_log( lt_logs ).

  ENDMETHOD.

  METHOD validateStatus.
    READ ENTITIES OF zi_registry IN LOCAL MODE
  ENTITY Registry
  FIELDS ( GroupId Status )
  WITH CORRESPONDING #( keys )
  RESULT DATA(lt_registry).

    LOOP AT lt_registry ASSIGNING FIELD-SYMBOL(<ls_registry>).
      DATA lt_logs TYPE ztlogtask.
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
                     text     = lo_application_ex->mv_detail )
          ) TO reported-registry.
          APPEND  VALUE #( object_id    = <ls_registry>-GroupId
                object_id_type  = zcl_log_registry=>gc_registry_type
                action_type = zcl_log_registry=>gc_action_update
                log_result  = zcl_log_registry=>gc_result_fail
              remarks = |Update Status for {  <ls_registry>-GroupId } fail: { lo_application_ex->mv_detail }| ) TO lt_logs.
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
*    IF requested_authorizations-%action-scanVersion = if_abap_behv=>mk-on.
*      AUTHORITY-CHECK OBJECT 'Z_REGISTRY'
*        ID 'ACTVT' FIELD '16' ID 'ZGP9ACTION' FIELD 'RUN_JOB'.
*      result-%action-scanVersion = COND #( WHEN sy-subrc = 0
*                                                 THEN if_abap_behv=>auth-allowed
*                                                 ELSE if_abap_behv=>auth-unauthorized ).
*    ENDIF.

  ENDMETHOD.



*  METHOD scanVersion.
*        CALL FUNCTION 'Z_TRIGGER_MANUAL' STARTING NEW TASK 'SCAN_MANUAL'.
*
*     if sy-subrc = 0.
*        APPEND VALUE #(
*             %msg = new_message_with_text(
*            severity = if_abap_behv_message=>severity-success
*            text = 'Scan started successfully.' )
*         ) to reported-registry.
*     endif.
*  ENDMETHOD.

  METHOD get_global_features.
      AUTHORITY-CHECK OBJECT 'Z_REGISTRY'
            ID 'ACTVT' FIELD '02' ID 'ACTVT' FIELD '01'.
            result-%create = COND #( WHEN sy-subrc = 0
                             THEN if_abap_behv=>auth-allowed
                             ELSE if_abap_behv=>auth-unauthorized ).
             result-%update = COND #( WHEN sy-subrc = 0
             THEN if_abap_behv=>auth-allowed
             ELSE if_abap_behv=>auth-unauthorized ).
  ENDMETHOD.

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
