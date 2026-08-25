CLASS zcl_version_generator DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_version_result,
        mapped   TYPE RESPONSE FOR MAPPED EARLY zi_registry,
        reported TYPE RESPONSE FOR REPORTED EARLY zi_registry,
        failed   TYPE RESPONSE FOR FAILED EARLY zi_registry,
      END OF ty_version_result,

      BEGIN OF ty_Registry,
        GroupId      TYPE zgp9_grp_id_de,
        GroupName    TYPE zgp9_grp_name_de,
        GroupType    TYPE zgp9_grp_type_de,
        VersionNo    TYPE n LENGTH 4,
        Status       TYPE zgp9_grp_stat_de,
        RegisteredBy TYPE uname,
        RegisteredAt TYPE timestamp,
        LastChangeAt TYPE abp_locinst_lastchange_tstmpl,
        Description  TYPE c LENGTH 255,
        Namespace    TYPE /iwfnd/med_mdl_namespace,
      END OF ty_Registry,
      BEGIN OF ty_Version,
        VersionId     TYPE sysuuid_x16,
        GroupId       TYPE zgp9_grp_id_de,
        VersionNo     TYPE n LENGTH 6,
        GroupHash     TYPE c LENGTH 64,
        Status        TYPE zgp9_vrs_stat_de,
        CreatedBy     TYPE uname,
        CreatedAt     TYPE timestamp,
        TriggerType   TYPE c LENGTH 1,
        LatestVersion TYPE xfeld,
      END OF ty_Version.

    TYPES: tt_Version       TYPE SORTED TABLE OF ty_Version
                                WITH UNIQUE KEY VersionId,
           tt_Registry      TYPE SORTED TABLE OF ty_Registry
                  WITH UNIQUE KEY GroupId,
           tt_registry_keys TYPE TABLE FOR ACTION IMPORT zi_registry\\registry~generateversion.
    "! Main entry point. Pass the RAP keys (from action handler) or build
    "! equivalent key table in background job. Reads data itself and issues
    "! exactly one MODIFY ENTITIES for all registry entries.
    METHODS generate
      IMPORTING
                it_keys          TYPE tt_registry_keys
                iv_auto          TYPE abap_bool DEFAULT abap_true
      RETURNING
                VALUE(rs_result) TYPE ty_version_result
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS xml_to_gzip
      IMPORTING iv_xml         TYPE string
      RETURNING VALUE(rv_gzip) TYPE xstring
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS gzip_to_xml
      IMPORTING iv_gzip       TYPE xstring
      RETURNING VALUE(rv_xml) TYPE string
      RAISING   zcx_gsu26gp9.
  PRIVATE SECTION.

    " Accumulated payloads built per registry entry before the single MODIFY
    TYPES:
      BEGIN OF ty_version_payload,
        registry_tky   TYPE zi_registry-GroupId,         " %tky of registry row
        version_no     TYPE numc4,
        group_hash     TYPE zi_version-GroupHash,
        trigger_type   TYPE zi_version-TriggerType,
        detail_targets TYPE TABLE FOR CREATE zi_version\_Detail,
      END OF ty_version_payload,
      tt_version_read    TYPE TABLE FOR READ RESULT zi_registry\\registry\_version,
      tt_registry_read   TYPE TABLE FOR READ RESULT zi_registry\\registry,
      tt_version_payload TYPE TABLE OF ty_version_payload.

    TYPES:
      BEGIN OF ty_obsolete_version,
        version_tky TYPE zi_version-VersionId,           " %tky of version to mark false
      END OF ty_obsolete_version,
      tt_obsolete_version TYPE TABLE OF ty_obsolete_version.

    METHODS read_registry
      IMPORTING
        it_keys     TYPE tt_registry_keys
      EXPORTING
        et_registry TYPE tt_registry_read
        et_version  TYPE tt_version_read.

    METHODS prepare_v2
      IMPORTING
        is_registry TYPE ty_registry
        it_version  TYPE tt_version
        iv_initial  TYPE abap_bool
           iv_auto TYPE abap_bool
      EXPORTING
        es_payload  TYPE ty_version_payload
      RAISING
        zcx_gsu26gp9.

    METHODS prepare_v4
      IMPORTING
        is_registry TYPE ty_registry
        it_version  TYPE tt_version
        iv_initial  TYPE abap_bool
        iv_auto TYPE abap_bool
      EXPORTING
        es_payload  TYPE ty_version_payload
      RAISING
        zcx_gsu26gp9.

    METHODS persist
      IMPORTING
        it_payloads      TYPE tt_version_payload
        it_all_versions  TYPE tt_version_read
      RETURNING
        VALUE(rs_result) TYPE ty_version_result.

ENDCLASS.



CLASS zcl_version_generator IMPLEMENTATION.


  METHOD generate.

    " --- 1. Read all registry rows and their latest versions ---


    read_registry( EXPORTING it_keys = it_keys
                   IMPORTING et_registry = DATA(lt_registry)
                             et_version  = DATA(lt_all_versions) ).
    DATA lt_v2_keys TYPE zcl_registry_helper=>tt_v2_keys.
    DATA lt_v4_keys TYPE zcl_registry_helper=>tt_v4_keys.

    LOOP AT lt_registry INTO DATA(ls_registry).
      CASE ls_registry-GroupType.
        WHEN '001'.
          IF ls_registry-VersionNo IS INITIAL.
            zcx_gsu26gp9=>raise_invalid_input( iv_field =  'Version No').
            "  CONTINUE.
          ENDIF.

          APPEND VALUE #(
            service_name     = ls_registry-GroupName
            service_version = ls_registry-VersionNo )
            TO lt_v2_keys.

        WHEN '002'.
          APPEND VALUE #( group_name = ls_registry-GroupName )
            TO lt_v4_keys.

        WHEN OTHERS.

      ENDCASE.
    ENDLOOP.

    " Step 2:Check active
    DATA(lt_v2_hits) = zcl_registry_helper=>fetch_existing_v2( lt_v2_keys ).
    DATA(lt_v4_hits) = zcl_registry_helper=>fetch_existing_v4( lt_v4_keys ).
    " --- 2. Prepare payloads per registry entry (no DB write yet) ---
    DATA lt_payloads TYPE tt_version_payload.
    DELETE lt_all_versions
              WHERE LatestVersion <> abap_true.

    LOOP AT lt_registry INTO ls_registry.

      IF zcl_registry_helper=>is_v2_found(
               iv_service_name = ls_registry-GroupName
               iv_version_no   = ls_registry-VersionNo
               it_hits         = lt_v2_hits ) = abap_true
               OR zcl_registry_helper=>is_v4_found(
               iv_service_name = ls_registry-GroupName
               it_hits         = lt_v4_hits ) = abap_true .

        " Filter versions belonging to this registry entry.
        DATA lt_versions_for_entry TYPE tt_Version.

        LOOP AT lt_all_versions INTO DATA(ls_version)
          WHERE GroupId = ls_registry-GroupId.

          APPEND CORRESPONDING #( ls_version ) TO lt_versions_for_entry.

        ENDLOOP.

        DATA(lv_initial) = xsdbool( lt_versions_for_entry IS INITIAL ).

        DATA ls_payload TYPE ty_version_payload.
        ls_payload-registry_tky = ls_registry-GroupId.

        CASE ls_registry-GroupType.
          WHEN '001'.
            prepare_v2(
              EXPORTING
                is_registry = CORRESPONDING #( ls_registry )
                it_version  =  lt_versions_for_entry
                iv_initial  = lv_initial
                iv_auto = iv_auto
              IMPORTING
                es_payload  = ls_payload ).

          WHEN '002'.
            prepare_v4(
              EXPORTING
                is_registry = CORRESPONDING #( ls_registry )
                it_version  = lt_versions_for_entry
                iv_initial  = lv_initial
                 iv_auto = iv_auto
              IMPORTING
                es_payload  = ls_payload ).

          WHEN OTHERS.
            CONTINUE.   " unsupported type, skip silently
        ENDCASE.

        APPEND ls_payload TO lt_payloads.
      ELSE.
        zcx_gsu26gp9=>raise_unpublished_service(
          iv_group_name = ls_registry-GroupName
          iv_version_no =  ls_registry-VersionNo ).
        "CONTINUE.
      ENDIF.
    ENDLOOP.

    " --- 3. One single MODIFY for all prepared payloads ---
    IF lt_payloads IS NOT INITIAL.
      DATA(ls_persist_result) = persist(
                                  it_payloads     = lt_payloads
                                  it_all_versions = CORRESPONDING #( lt_all_versions ) ).
      " Merge persist result into overall result
      APPEND LINES OF ls_persist_result-mapped-version    TO rs_result-mapped-version.
      APPEND LINES OF ls_persist_result-reported-registry TO rs_result-reported-registry.
      APPEND LINES OF ls_persist_result-failed-registry   TO rs_result-failed-registry.
      APPEND LINES OF ls_persist_result-mapped-detail     TO rs_result-mapped-detail.
    ENDIF.

  ENDMETHOD.


  METHOD read_registry.
    READ ENTITIES OF zi_registry PRIVILEGED
      ENTITY Registry
      ALL FIELDS
       WITH CORRESPONDING #( it_keys )
      RESULT et_registry.

    " Read associated versions for all registry entries at once
    READ ENTITIES OF zi_registry PRIVILEGED
      ENTITY Registry BY \_Version
      FIELDS ( VersionNo LatestVersion GroupHash Status GroupId )
      WITH CORRESPONDING #( it_keys )
     RESULT et_version.

  ENDMETHOD.


  METHOD prepare_v2.
    " Fetch metadata V2
    DATA(lv_metadata_v2) = zcl_dtl_metadata_provider=>fetch_metadata_xml_v2(
                             iv_service_name = is_registry-GroupName
                             iv_version      = is_registry-VersionNo
                             iv_namespace = is_registry-namespace ).

    " Calculate group hash
    DATA(lv_group_hash) = zcl_dtl_metadata_provider=>calculate_hash(
                            iv_metadata   = lv_metadata_v2
                            iv_group_name = is_registry-GroupName ).

    " ZIP
    DATA(lv_metadata_zip) = xml_to_gzip( iv_xml = lv_metadata_v2 ).

    " Determine version number; guard against identical hash
    DATA lv_version_no TYPE numc4.
    IF iv_initial = abap_false.
      ASSIGN it_version[ 1 ] TO FIELD-SYMBOL(<ls_version>).
      lv_version_no = <ls_version>-VersionNo + 1.
      IF <ls_version>-GroupHash = lv_group_hash.
        zcx_gsu26gp9=>raise_identical_hash( iv_group_id = <ls_version>-GroupId ).
      ENDIF.
    ELSE.
      lv_version_no = 1.
    ENDIF.

    " Fill payload — single detail entry for 001
    es_payload-version_no   = lv_version_no.
    es_payload-group_hash   = lv_group_hash.
   es_payload-trigger_type = COND #(
  WHEN iv_auto = abap_true THEN 'A'
  ELSE 'M' ).
    APPEND VALUE #(
      %cid_ref = |NEW_VERSION_{ is_registry-GroupId }|
      %target  = VALUE #(
        ( %cid         = |NEW_DETAIL_{ is_registry-GroupId }|
          ServiceDefId = is_registry-GroupName
          ServiceHash  = lv_group_hash
          MetadataXml  = lv_metadata_zip )
      )
    ) TO es_payload-detail_targets.

  ENDMETHOD.


  METHOD prepare_v4.
    DATA lv_metadata_zip TYPE string.

    " Fetch all service metadata V4 for the group
    DATA(lt_metadata_v4) = zcl_dtl_metadata_provider=>fetch_metadata_xml_v4(
                             iv_group_id = is_registry-GroupName ).

    " Hash + encode each service, accumulate detail targets
    LOOP AT lt_metadata_v4 INTO DATA(ls_metadata_v4).

      DATA(lv_service_hash) = zcl_dtl_metadata_provider=>calculate_hash(
                                iv_metadata   = ls_metadata_v4-metadata_xml
                                iv_group_name = CONV #( ls_metadata_v4-iv_service_name ) ).

      lv_metadata_zip = xml_to_gzip(
                             iv_xml = ls_metadata_v4-metadata_xml ).

      APPEND VALUE #(
        %cid_ref = |NEW_VERSION_{ is_registry-GroupId }|
        %target  = VALUE #(
          ( %cid         = |DETAIL_{ is_registry-GroupId }_{ sy-tabix }|
            ServiceDefId = ls_metadata_v4-iv_service_name
            ServiceHash  = lv_service_hash
            MetadataXml  = lv_metadata_zip )
        )
      ) TO es_payload-detail_targets.

    ENDLOOP.

    " Combined group hash across all services
*    DATA(lv_combined_xml) = REDUCE string(
*      INIT lv_all = ``
*      FOR ls_hash IN lt_metadata_v4
*      NEXT lv_all = lv_all && ls_hash-metadata_xml ).
*
*    DATA(lv_group_hash) = zcl_dtl_metadata_provider=>calculate_hash(
*                            iv_metadata   = lv_combined_xml
*                            iv_group_name = is_registry-GroupName ).
    SORT lt_metadata_v4 BY iv_service_name.
    DATA(lv_combined_hashes) = REDUCE string(
          INIT lv_all = ``
          FOR ls_hash IN lt_metadata_v4
          NEXT lv_all = lv_all &&
                        zcl_dtl_metadata_provider=>calculate_hash(
                            iv_metadata   = ls_hash-metadata_xml
                            iv_group_name = is_registry-GroupName ) ).

    DATA(lv_group_hash) = zcl_dtl_metadata_provider=>calculate_hash(
                            iv_metadata   = lv_combined_hashes
                            iv_group_name = is_registry-GroupName ).
    " Determine version number; guard against identical hash
    DATA lv_version_no TYPE numc4.
    IF iv_initial = abap_false.
      ASSIGN it_version[ 1 ] TO FIELD-SYMBOL(<ls_version>).
      lv_version_no = <ls_version>-VersionNo + 1.
      IF <ls_version>-GroupHash = lv_group_hash.
        zcx_gsu26gp9=>raise_identical_hash( iv_group_id = <ls_version>-GroupId ).
      ENDIF.
    ELSE.
      lv_version_no = 1.
    ENDIF.

    " Fill payload
    es_payload-version_no   = lv_version_no.
    es_payload-group_hash   = lv_group_hash.
   es_payload-trigger_type = COND #(
  WHEN iv_auto = abap_true THEN 'A'
  ELSE 'M' ).

  ENDMETHOD.


  METHOD persist.

    " Build: version obsolete update table (all groups combined)
    DATA lt_version_updates TYPE TABLE FOR UPDATE zi_registry\\Version.
    LOOP AT it_all_versions INTO DATA(ls_ver) WHERE LatestVersion = abap_true.
      APPEND VALUE #( %tky = ls_ver-%tky  LatestVersion = abap_false )
        TO lt_version_updates.
    ENDLOOP.

    " Build: new version create table + detail targets (all groups combined)
    DATA lt_new_versions  TYPE TABLE FOR CREATE zi_registry\\Registry\_Version.
    DATA lt_new_details   TYPE TABLE FOR CREATE zi_version\_Detail.

    LOOP AT it_payloads INTO DATA(ls_payload).
      DATA(lv_cid) = |NEW_VERSION_{ ls_payload-registry_tky }|.

      APPEND VALUE #(
        %tky    = VALUE #( GroupId = ls_payload-registry_tky )
        %target = VALUE #(
          ( %cid         = lv_cid
            VersionNo    = ls_payload-version_no
            GroupHash    = ls_payload-group_hash
            LatestVersion = abap_true
            Status       = 'A'
            TriggerType  = ls_payload-trigger_type )
        )
      ) TO lt_new_versions.

      " Append this registry's detail targets into the combined detail table
      APPEND LINES OF ls_payload-detail_targets TO lt_new_details.
    ENDLOOP.

    " THE single MODIFY call for all registry entries
    MODIFY ENTITIES OF zi_registry PRIVILEGED
      ENTITY Version
        UPDATE FIELDS ( LatestVersion )
        WITH lt_version_updates
      ENTITY Registry
        CREATE BY \_Version
        FIELDS ( VersionNo GroupHash Status TriggerType LatestVersion )
        WITH lt_new_versions
      ENTITY Version
        CREATE BY \_Detail
        FIELDS ( ServiceDefId ServiceHash MetadataXml )
        WITH lt_new_details
      MAPPED   rs_result-mapped
      REPORTED rs_result-reported
      FAILED   rs_result-failed.

  ENDMETHOD.


  METHOD xml_to_gzip.

    DATA lv_raw TYPE xstring.
    TRY.
        lv_raw = cl_abap_codepage=>convert_to(
                    source   = iv_xml
                    codepage = 'UTF-8' ).
        cl_abap_gzip=>compress_binary(
            EXPORTING
              raw_in = lv_raw
            IMPORTING
              gzip_out = rv_gzip ).
      CATCH cx_parameter_invalid_range
            cx_sy_codepage_converter_init
            cx_sy_conversion_codepage.

        zcx_gsu26gp9=>raise_gzip_failed(
          iv_direction = |XML to gzip|
          iv_context   = |gzip fail|
        ).
    ENDTRY.
  ENDMETHOD.


  METHOD gzip_to_xml.

    DATA lv_raw TYPE xstring.
    TRY.
        cl_abap_gzip=>decompress_binary(
          EXPORTING
            gzip_in = iv_gzip
          IMPORTING
            raw_out = lv_raw ).
        rv_xml = cl_abap_codepage=>convert_from(
                   source   = lv_raw
                   codepage = 'UTF-8' ).
      CATCH cx_parameter_invalid_range
            cx_sy_codepage_converter_init
            cx_sy_conversion_codepage.

        zcx_gsu26gp9=>raise_gzip_failed(
        iv_direction = |Gzip to XML|
        iv_context   = |Gzip fail|
      ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
