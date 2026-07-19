CLASS zcl_ce_published_service DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_result,
             servicename  TYPE c LENGTH 30,
             odataversion TYPE c LENGTH 2,
             version      TYPE c LENGTH 4,
             CreatedBy    TYPE uname,
             CreatedAt    TYPE tzntstmps,
             ChangedAt    TYPE tzntstmps,
           END OF ty_result,
           tt_result TYPE STANDARD TABLE OF ty_result WITH EMPTY KEY,
           ty_tmstmp TYPE RANGE OF tzntstmps .

    METHODS:
      read_v2
        IMPORTING iv_service_name  TYPE string OPTIONAL
                  iv_created_by    TYPE string OPTIONAL
                  it_created_at    TYPE ty_tmstmp OPTIONAL
        RETURNING VALUE(rt_result) TYPE tt_result,

      read_v4
        IMPORTING iv_service_name  TYPE string OPTIONAL
                  iv_created_by    TYPE string OPTIONAL
                  it_created_at    TYPE ty_tmstmp OPTIONAL
        RETURNING VALUE(rt_result) TYPE tt_result,

      merge_and_dedup
        IMPORTING it_v2            TYPE tt_result
                  it_v4            TYPE tt_result
        RETURNING VALUE(rt_result) TYPE tt_result.
ENDCLASS.

CLASS zcl_ce_published_service IMPLEMENTATION.

  METHOD if_rap_query_provider~select.

    DATA lt_v2     TYPE tt_result.
    DATA lt_v4     TYPE tt_result.
    DATA lt_result TYPE tt_result.
    DATA lt_created_at TYPE RANGE OF tzntstmps.

    TRY.
        DATA(lt_all_ranges) = io_request->get_filter( )->get_as_ranges( ).

        DATA(lv_version_filter) = COND #(
          WHEN line_exists( lt_all_ranges[ name = 'ODATAVERSION' ] )
          THEN to_upper( lt_all_ranges[ name = 'ODATAVERSION' ]-range[ 1 ]-low ) ).

        DATA(lv_name_filter) = COND #(
          WHEN line_exists( lt_all_ranges[ name = 'SERVICENAME' ] )
          THEN lt_all_ranges[ name = 'SERVICENAME' ]-range[ 1 ]-low ).

        DATA(lv_createdby_filter) = COND #(
          WHEN line_exists( lt_all_ranges[ name = 'CREATEDBY' ] )
          THEN lt_all_ranges[ name = 'CREATEDBY' ]-range[ 1 ]-low ).

        " ---- CreatedAt range (eq / bt / gt / lt...)
        IF line_exists( lt_all_ranges[ name = 'CREATEDAT' ] ).
          lt_created_at = CORRESPONDING #( lt_all_ranges[ name = 'CREATEDAT' ]-range ).
        ENDIF.


        CASE lv_version_filter.
          WHEN 'V2'.
            lt_v2 = read_v2( iv_service_name = lv_name_filter
                              iv_created_by   = lv_createdby_filter
                              it_created_at   = lt_created_at ).
          WHEN 'V4'.
            lt_v4 = read_v4( iv_service_name = lv_name_filter
                              iv_created_by   = lv_createdby_filter
                              it_created_at   = lt_created_at ).
          WHEN OTHERS.
            lt_v2 = read_v2( iv_service_name = lv_name_filter
                              iv_created_by   = lv_createdby_filter
                              it_created_at   = lt_created_at ).
            lt_v4 = read_v4( iv_service_name = lv_name_filter
                              iv_created_by   = lv_createdby_filter
                              it_created_at   = lt_created_at ).
        ENDCASE.

        lt_result = merge_and_dedup( it_v2 = lt_v2 it_v4 = lt_v4 ).

        SORT lt_result BY servicename.

        IF io_request->is_total_numb_of_rec_requested( ).
          io_response->set_total_number_of_records( lines( lt_result ) ).
        ENDIF.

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

      CATCH cx_rap_query_filter_no_range.
        lt_v2 = read_v2( ).
        lt_v4 = read_v4( ).
        lt_result = merge_and_dedup( it_v2 = lt_v2 it_v4 = lt_v4 ).
        SORT lt_result BY servicename.
        io_response->set_data( lt_result ).
    ENDTRY.

  ENDMETHOD.

  METHOD read_v2.
    DATA(lv_pattern) = |%{ iv_service_name }%|.

    SELECT object_name      AS servicename,
           service_version  AS version,
           created_by       AS CreatedBy,
           created_timestmp AS CreatedAt,
           changed_timestmp AS ChangedAt
      FROM /iwfnd/i_med_srh
      WHERE process_mode = 'C'
        AND ( object_name LIKE @lv_pattern )
        AND ( created_by  =  @iv_created_by )
        AND created_timestmp IN @it_created_at
      INTO CORRESPONDING FIELDS OF TABLE @rt_result
      UP TO 100 ROWS.

    LOOP AT rt_result ASSIGNING FIELD-SYMBOL(<v2>).
      <v2>-odataversion = 'V2'.
    ENDLOOP.
  ENDMETHOD.

  METHOD read_v4.
    DATA(lv_pattern) = |%{ iv_service_name }%|.

    SELECT group_id    AS servicename,
           created_by  AS CreatedBy,
           created_ts  AS CreatedAt,
           changed_ts  AS ChangedAt
      FROM /iwfnd/c_v4_msgr
      WHERE ( group_id   LIKE @lv_pattern )
        AND ( created_by =  @iv_created_by )
        AND created_ts IN @it_created_at
      INTO CORRESPONDING FIELDS OF TABLE @rt_result
      UP TO 100 ROWS.

    LOOP AT rt_result ASSIGNING FIELD-SYMBOL(<v4>).
      <v4>-odataversion = 'V4'.
      <v4>-version      = ''.
    ENDLOOP.
  ENDMETHOD.

  METHOD merge_and_dedup.
    DATA lt_all TYPE tt_result.

    APPEND LINES OF it_v2 TO lt_all.
    APPEND LINES OF it_v4 TO lt_all.

    SORT lt_all BY servicename odataversion DESCENDING.
    DELETE ADJACENT DUPLICATES FROM lt_all COMPARING servicename.

    rt_result = lt_all.
  ENDMETHOD.

ENDCLASS.
