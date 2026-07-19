CLASS zcl_ce_service_def DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_result,
             serviceid      TYPE c LENGTH 80,
             groupid        TYPE c LENGTH 80,
             repositoryid   TYPE c LENGTH 80,
             serviceversion TYPE c LENGTH 10,
             systemalias    TYPE c LENGTH 40,
           END OF ty_result,
           tt_result TYPE STANDARD TABLE OF ty_result WITH EMPTY KEY.

    METHODS:
      read_definitions
        IMPORTING iv_group_id      TYPE /iwfnd/v4_med_group_id
        RETURNING VALUE(rt_result) TYPE tt_result
        RAISING zcx_gsu26gp9.
ENDCLASS.

CLASS zcl_ce_service_def IMPLEMENTATION.

  METHOD if_rap_query_provider~select.

    DATA lt_result TYPE tt_result.

    DATA(lt_params) = io_request->get_parameters( ).

    DATA(lv_group_id) = COND #(
      WHEN line_exists( lt_params[ parameter_name = 'P_GROUP_ID' ] )
      THEN lt_params[ parameter_name = 'P_GROUP_ID' ]-value ).
    TRY.
        lt_result = read_definitions( iv_group_id = CONV #( lv_group_id ) ).

    CATCH zcx_gsu26gp9 INTO DATA(lx_error).
        return.
    ENDTRY.
    SORT lt_result BY serviceid.

    IF io_request->is_total_numb_of_rec_requested( ).
      io_response->set_total_number_of_records( lines( lt_result ) ).
    ENDIF.

    " ---- paging ----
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
 METHOD read_definitions.

    DATA: lv_system_alias   TYPE /iwfnd/if_v4_routing_types=>ty_e_system_alias,
          lt_bep_group_info TYPE /iwfnd/if_v4_publishing_types=>ty_t_bep_group_info.

    " ---- gọi method đã tách sẵn ở class gốc ----
    zcl_dtl_metadata_provider=>get_bep_group_info(
      EXPORTING iv_group_id       = iv_group_id
      IMPORTING ev_system_alias   = lv_system_alias
                et_bep_group_info = lt_bep_group_info ).

    FIELD-SYMBOLS: <ls_group>   TYPE /iwfnd/if_v4_publishing_types=>ty_s_bep_group_info,
                   <ls_service> TYPE /iwfnd/if_v4_publishing_types=>ty_s_bep_service_info.

    READ TABLE lt_bep_group_info ASSIGNING <ls_group> INDEX 1.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    LOOP AT <ls_group>-t_service_info ASSIGNING <ls_service>.
      APPEND VALUE #(
        serviceid      = <ls_service>-service_id
        groupid        = iv_group_id
        repositoryid   = <ls_service>-repository_id
        serviceversion = <ls_service>-service_version
        systemalias    = lv_system_alias
      ) TO rt_result.
    ENDLOOP.

  ENDMETHOD.


ENDCLASS.
