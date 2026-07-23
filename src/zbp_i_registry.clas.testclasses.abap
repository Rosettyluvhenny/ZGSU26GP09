" Place this local test class at the end of the behavior pool implementation
" that contains lhc_detail.
CLASS ltc_zi_registry_send_email DEFINITION
  FINAL
  FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    CONSTANTS gc_cid TYPE string VALUE 'UT_SEND_EMAIL'.

    METHODS rejects_missing_html       FOR TESTING.
    METHODS rejects_missing_recipients FOR TESTING.
    METHODS html_checked_before_recip   FOR TESTING.
ENDCLASS.


CLASS ltc_zi_registry_send_email IMPLEMENTATION.

  METHOD rejects_missing_html.
    MODIFY ENTITIES OF zi_registry
      ENTITY Detail
      EXECUTE sendEmail FROM VALUE #(
        ( %cid = gc_cid
          %param = VALUE #(
            HtmlContent = ``
            Recipients  = `unit.test@example.com`
            Subject     = `ABAP Unit - must not be sent` ) ) )
      RESULT   DATA(lt_result)
      FAILED   DATA(ls_failed)
      REPORTED DATA(ls_reported).

    cl_abap_unit_assert=>assert_initial(
      act = ls_failed
      msg = `Input validation must be returned as an action result` ).

    cl_abap_unit_assert=>assert_initial(
      act = ls_reported
      msg = `No RAP error message is expected for this validation branch` ).

    cl_abap_unit_assert=>assert_equals(
      exp = 1
      act = lines( lt_result )
      msg = `The action must return exactly one response` ).

    ASSIGN lt_result[ KEY cid COMPONENTS %cid = gc_cid ]
      TO FIELD-SYMBOL(<ls_result>).
    cl_abap_unit_assert=>assert_subrc(
      exp = 0
      act = sy-subrc
      msg = `The response must preserve the request CID` ).

    cl_abap_unit_assert=>assert_equals(
      exp = abap_false
      act = <ls_result>-%param-success
      msg = `A request without HtmlContent must fail` ).

    cl_abap_unit_assert=>assert_not_initial(
      act = <ls_result>-%param-message
      msg = `A validation message must be returned` ).

    cl_abap_unit_assert=>assert_true(
      act = xsdbool( <ls_result>-%param-message CS 'HtmlContent' )
      msg = `The message must identify HtmlContent` ).
  ENDMETHOD.


  METHOD rejects_missing_recipients.
    MODIFY ENTITIES OF zi_registry
      ENTITY Detail
      EXECUTE sendEmail FROM VALUE #(
        ( %cid = gc_cid
          %param = VALUE #(
            HtmlContent = `<p>ABAP Unit</p>`
            Recipients  = ``
            Subject     = `ABAP Unit - must not be sent` ) ) )
      RESULT   DATA(lt_result)
      FAILED   DATA(ls_failed)
      REPORTED DATA(ls_reported).

    cl_abap_unit_assert=>assert_initial( act = ls_failed ).
    cl_abap_unit_assert=>assert_initial( act = ls_reported ).
    cl_abap_unit_assert=>assert_equals(
      exp = 1
      act = lines( lt_result ) ).

    ASSIGN lt_result[ KEY cid COMPONENTS %cid = gc_cid ]
      TO FIELD-SYMBOL(<ls_result>).
    cl_abap_unit_assert=>assert_subrc( exp = 0 act = sy-subrc ).

    cl_abap_unit_assert=>assert_equals(
      exp = abap_false
      act = <ls_result>-%param-success
      msg = `A request without Recipients must fail` ).

    cl_abap_unit_assert=>assert_not_initial(
      act = <ls_result>-%param-message
      msg = `A validation message must be returned` ).

    cl_abap_unit_assert=>assert_true(
      act = xsdbool( <ls_result>-%param-message CS 'Recipients' )
      msg = `The message must identify Recipients` ).
  ENDMETHOD.


  METHOD html_checked_before_recip.
    MODIFY ENTITIES OF zi_registry
      ENTITY Detail
      EXECUTE sendEmail FROM VALUE #(
        ( %cid = gc_cid
          %param = VALUE #(
            HtmlContent = ``
            Recipients  = ``
            Subject     = `ABAP Unit - must not be sent` ) ) )
      RESULT DATA(lt_result).

    ASSIGN lt_result[ KEY cid COMPONENTS %cid = gc_cid ]
      TO FIELD-SYMBOL(<ls_result>).
    cl_abap_unit_assert=>assert_subrc( exp = 0 act = sy-subrc ).

    cl_abap_unit_assert=>assert_true(
      act = xsdbool( <ls_result>-%param-message CS 'HtmlContent' )
      msg = `HtmlContent must be validated first` ).

    cl_abap_unit_assert=>assert_false(
      act = xsdbool( <ls_result>-%param-message CS 'Recipients' )
      msg = `Processing must return after the first validation error` ).
  ENDMETHOD.

ENDCLASS.
