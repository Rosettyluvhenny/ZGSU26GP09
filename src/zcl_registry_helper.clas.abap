
CLASS zcl_registry_helper DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      " ── V2 lookup key ──────────────────────────────────────
      BEGIN OF ty_v2_key,
        service_name     TYPE /iwfnd/med_mdl_service_grp_id,
        service_version TYPE /iwfnd/med_mdl_version,
        description     TYPE /iwfnd/med_mdl_description,
        namespace      TYPE /iwfnd/med_mdl_namespace,
      END OF ty_v2_key,
      tt_v2_keys TYPE STANDARD TABLE OF ty_v2_key
                      WITH DEFAULT KEY,

      " ── V4 lookup key ──────────────────────────────────────
      BEGIN OF ty_v4_key,
        group_name TYPE /iwfnd/v4_med_group_id,
      END OF ty_v4_key,
      tt_v4_keys TYPE STANDARD TABLE OF ty_v4_key
                      WITH DEFAULT KEY,

      " ── V2 enrichment result ───────────────────────────────
      BEGIN OF ty_v2_metadata,
        service_name   TYPE /iwfnd/med_mdl_srg_name,
        group_version TYPE /iwfnd/med_mdl_version,
        group_name    TYPE /iwfnd/med_mdl_service_grp_id,
        description   TYPE /iwfnd/med_mdl_description,
        namespace     TYPE /iwfnd/med_mdl_namespace,
      END OF ty_v2_metadata,
      tt_v2_metadata TYPE STANDARD TABLE OF ty_v2_metadata
                          WITH KEY service_name group_version,

      " ── V4 enrichment result ───────────────────────────────
      " service_name = group_id intentionally (V4 has no separate display name)
      " namespace    = derived from TADIR → TDEVC join
      BEGIN OF ty_v4_metadata,
        group_id    TYPE /iwfnd/v4_med_group_id,
        group_name  TYPE /iwfnd/v4_med_group_id,   " same as group_id, by design
        description TYPE /iwfnd/v4_pub_description,             " from tdevc-namespace via tadir
      END OF ty_v4_metadata,
      tt_v4_metadata TYPE STANDARD TABLE OF ty_v4_metadata
                          WITH KEY group_id,
      " Duplicate check result
      BEGIN OF ty_duplicate,
        group_name TYPE /iwfnd/v4_med_group_id,
        version_no TYPE /iwfnd/med_mdl_version,
        group_id   TYPE /iwfnd/v4_med_group_id,
        group_type TYPE char4,   " '001' or '002'
      END OF ty_duplicate,
      tt_duplicates TYPE STANDARD TABLE OF ty_duplicate
                WITH DEFAULT KEY.

    CLASS-METHODS fetch_v2_extra
      IMPORTING it_keys          TYPE tt_v2_keys
      RETURNING VALUE(rt_result) TYPE tt_v2_metadata.

    CLASS-METHODS fetch_v4_extra
      IMPORTING it_keys          TYPE tt_v4_keys
      RETURNING VALUE(rt_result) TYPE tt_v4_metadata.

    CLASS-METHODS fetch_existing_v2
      IMPORTING it_keys        TYPE tt_v2_keys
      RETURNING VALUE(rt_hits) TYPE tt_v2_keys.

    CLASS-METHODS fetch_existing_v4
      IMPORTING it_keys        TYPE tt_v4_keys
      RETURNING VALUE(rt_hits) TYPE tt_v4_keys.

    CLASS-METHODS is_v2_found
      IMPORTING iv_service_name  TYPE /iwfnd/v4_med_group_id
                iv_version_no    TYPE /iwfnd/med_mdl_version
                it_hits          TYPE tt_v2_keys
      RETURNING VALUE(rv_result) TYPE abap_bool.

    CLASS-METHODS is_v4_found
      IMPORTING iv_service_name  TYPE /iwfnd/v4_med_group_id
                it_hits          TYPE tt_v4_keys
      RETURNING VALUE(rv_result) TYPE abap_bool.


    CLASS-METHODS check_duplicates_v2
      IMPORTING it_keys        TYPE tt_v2_keys
      RETURNING VALUE(rt_hits) TYPE tt_v2_keys.

    CLASS-METHODS check_duplicates_v4
      IMPORTING it_keys        TYPE tt_v4_keys
      RETURNING VALUE(rt_hits) TYPE tt_v4_keys.

CLASS-METHODS check_transition
      IMPORTING
        iv_group_id TYPE zgp9_grp_id_de
        iv_new_status  TYPE zgp9_grp_stat_de
      RETURNING VALUE(iv_logs) TYPE ztlogtask
      RAISING
        zcx_gsu26gp9.

  PRIVATE SECTION.

    CLASS-METHODS get_current_status
      IMPORTING
        iv_group_id TYPE zgp9_grp_id_de
      RETURNING
        VALUE(rv_status) TYPE zgp9_grp_stat_de.

    CLASS-METHODS is_transition_allowed
      IMPORTING
        iv_from_status TYPE zgp9_grp_stat_de
        iv_to_status   TYPE zgp9_grp_stat_de
      RETURNING
        VALUE(rv_valid) TYPE abap_bool.


ENDCLASS.

CLASS zcl_registry_helper IMPLEMENTATION.

  METHOD fetch_v2_extra.
    SELECT a~service_name as group_name,
           a~service_version as group_version,
           b~description as description,
           a~namespace as namespace
      FROM /iwfnd/i_med_srh AS a
      INNER JOIN /iwfnd/i_med_srt AS b
          ON a~srv_identifier = b~srv_identifier
          AND b~language = @sy-langu
      FOR ALL ENTRIES IN @it_keys
      WHERE service_name     = @it_keys-service_name
        AND service_version = @it_keys-service_version
     INTO CORRESPONDING FIELDS OF TABLE @rt_result.
  ENDMETHOD.

  METHOD fetch_v4_extra.
    CHECK it_keys IS NOT INITIAL.

    LOOP AT it_keys ASSIGNING FIELD-SYMBOL(<ls_key>).

      SELECT SINGLE group_id, description
        FROM /iwfnd/c_v4_msgt
        WHERE group_id = @<ls_key>-group_name
        AND language = @sy-langu
        INTO @DATA(lv_description).


      APPEND VALUE #(
        group_name    = <ls_key>-group_name " V4 has no separate display name, use group_id as group_name
        description    = COND #(
                         WHEN sy-subrc = 0
                         THEN lv_description
                         ELSE space )
      ) TO rt_result.

    ENDLOOP.
  ENDMETHOD.

  METHOD fetch_existing_v4.
    CHECK it_keys IS NOT INITIAL.

    SELECT group_id
      FROM /iwfnd/c_v4_msgr
      FOR ALL ENTRIES IN @it_keys
      WHERE group_id = @it_keys-group_name
      INTO TABLE @rt_hits.
  ENDMETHOD.

  METHOD fetch_existing_v2.
    CHECK it_keys IS NOT INITIAL.
    SELECT service_name,
           service_version,
           namespace
      FROM /iwfnd/i_med_srh
      FOR ALL ENTRIES IN @it_keys
      WHERE service_name     = @it_keys-service_name
        AND service_version = @it_keys-service_version
      INTO TABLE @rt_hits.
  ENDMETHOD.

  METHOD is_v2_found.
    rv_result = xsdbool(
      line_exists(
        it_hits[ service_name     = iv_service_name
                 service_version = iv_version_no ] ) ).
  ENDMETHOD.

  METHOD is_v4_found.
    rv_result = xsdbool(
      line_exists(
        it_hits[ group_name = iv_service_name ] ) ).
  ENDMETHOD.

  METHOD check_duplicates_v2.

    TYPES: BEGIN OF ty_local,
             group_name TYPE char36,
             version_no TYPE /iwfnd/med_mdl_version,
           END OF ty_local.

    DATA lt_local TYPE STANDARD TABLE OF ty_local WITH DEFAULT KEY.

    lt_local = VALUE #(
      FOR ls IN it_keys (
        group_name = ls-service_name
        version_no = ls-service_version ) ).

    SELECT group_name, version_no
      FROM zgp9_registry
      FOR ALL ENTRIES IN @lt_local
      WHERE group_name = @lt_local-group_name
        AND version_no = @lt_local-version_no
        AND group_type = '001'
        AND status     <> 'A'
      INTO TABLE @DATA(lt_raw).

    rt_hits = VALUE #(
      FOR ls_raw IN lt_raw (
        service_name     = ls_raw-group_name
        service_version = ls_raw-version_no ) ).
  ENDMETHOD.

  METHOD check_duplicates_v4.
    " Find V4 entries already in registry with status != 'A'
    CHECK it_keys IS NOT INITIAL.

    SELECT group_name
      FROM zgp9_registry
      FOR ALL ENTRIES IN @it_keys
      WHERE group_name   = @it_keys-group_name
        AND group_type = '002'
        AND status     <> 'A'
      INTO TABLE @DATA(lt_raw).

    rt_hits = VALUE #(
      FOR ls IN lt_raw ( group_name = ls-group_name ) ).
  ENDMETHOD.

  METHOD get_current_status.

    SELECT SINGLE status
      FROM zgp9_registry
      WHERE group_id = @iv_group_id
      INTO @rv_status.

  ENDMETHOD.


  METHOD is_transition_allowed.

    SELECT SINGLE @abap_true
      FROM zgp9_stat_trans
      WHERE from_stat_id = @iv_from_status
        AND to_stat_id   = @iv_to_status
      INTO @rv_valid.

    IF sy-subrc <> 0.
      rv_valid = abap_false.
    ENDIF.

  ENDMETHOD.


  METHOD check_transition.
    DATA lt_logs TYPE ztlogtask.
    DATA(lv_old_status) =
      get_current_status(
        iv_group_id = iv_group_id ).

    " Create -> chưa có DB record
    IF lv_old_status IS INITIAL.
      RETURN.
    ENDIF.

    " Không đổi status
    IF lv_old_status = iv_new_status.
      RETURN.
    ENDIF.

    IF is_transition_allowed(
         iv_from_status = lv_old_status
         iv_to_status   = iv_new_status ) = abap_false.

     zcx_gsu26gp9=>raise_invalid_stat_trans(
       iv_group_id = iv_group_id
       iv_detail   = |Status from { lv_old_status } to { iv_new_status } is invalid|
     ).
    ELSE.
    APPEND VALUE #(
        object_id   = iv_group_id
         object_id_type  = zcl_log_registry=>gc_registry_type
        action_type = zcl_log_registry=>gc_action_update
        log_result  = zcl_log_registry=>gc_result_success
        remarks     = |Update status { iv_new_status } successfully!|
      ) TO lt_logs.
    ENDIF.
    iv_logs = lt_logs.
  ENDMETHOD.



ENDCLASS.
