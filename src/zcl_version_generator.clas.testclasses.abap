*"* use this source file for your ABAP unit test classes
" ABAP Unit test class for ZCL_VERSION_GENERATOR.
" Add this local test class after the production class implementation,
" or create it in the test include of ZCL_VERSION_GENERATOR.
CLASS ltcl_version_generator DEFINITION
  FINAL
  FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS:
      roundtrip_xml     FOR TESTING RAISING zcx_gsu26gp9,
      roundtrip_unicode FOR TESTING RAISING zcx_gsu26gp9,
      roundtrip_empty   FOR TESTING RAISING zcx_gsu26gp9,
      roundtrip_large   FOR TESTING RAISING zcx_gsu26gp9.
ENDCLASS.


CLASS ltcl_version_generator IMPLEMENTATION.

  METHOD roundtrip_xml.
    DATA(lv_xml) =
      |<?xml version="1.0" encoding="UTF-8"?>| &&
      |<service><name>SalesOrder</name><version>0001</version></service>|.

    DATA(lv_gzip) = zcl_version_generator=>xml_to_gzip( lv_xml ).
    DATA(lv_actual) = zcl_version_generator=>gzip_to_xml( lv_gzip ).

    cl_abap_unit_assert=>assert_not_initial(
      act = lv_gzip
      msg = 'Compressed payload must not be empty' ).

    cl_abap_unit_assert=>assert_equals(
      act = lv_actual
      exp = lv_xml
      msg = 'XML must remain unchanged after gzip round-trip' ).
  ENDMETHOD.


  METHOD roundtrip_unicode.
    DATA(lv_xml) =
      |<metadata><description>Tiếng Việt – 日本語 – äöü</description></metadata>|.

    DATA(lv_actual) = zcl_version_generator=>gzip_to_xml(
      zcl_version_generator=>xml_to_gzip( lv_xml ) ).

    cl_abap_unit_assert=>assert_equals(
      act = lv_actual
      exp = lv_xml
      msg = 'UTF-8 characters must survive gzip round-trip' ).
  ENDMETHOD.


  METHOD roundtrip_empty.
    DATA(lv_xml) = ``.

    DATA(lv_gzip) = zcl_version_generator=>xml_to_gzip( lv_xml ).
    DATA(lv_actual) = zcl_version_generator=>gzip_to_xml( lv_gzip ).

    cl_abap_unit_assert=>assert_not_initial(
      act = lv_gzip
      msg = 'Even an empty input must produce a gzip stream' ).

    cl_abap_unit_assert=>assert_equals(
      act = lv_actual
      exp = lv_xml
      msg = 'Empty input must remain empty after gzip round-trip' ).
  ENDMETHOD.


  METHOD roundtrip_large.
    DATA(lv_xml) = REDUCE string(
      INIT result = `<items>`
      FOR index = 1 UNTIL index > 1000
      NEXT result = result &&
        |<item id="{ index }">Metadata { index }</item>| ).
    lv_xml = lv_xml && `</items>`.

    DATA(lv_gzip) = zcl_version_generator=>xml_to_gzip( lv_xml ).
    DATA(lv_actual) = zcl_version_generator=>gzip_to_xml( lv_gzip ).

    cl_abap_unit_assert=>assert_equals(
      act = lv_actual
      exp = lv_xml
      msg = 'Large XML payload must remain unchanged' ).

    cl_abap_unit_assert=>assert_true(
      act = xsdbool( xstrlen( lv_gzip ) < strlen( lv_xml ) )
      msg = 'Repetitive XML should be smaller after compression' ).
  ENDMETHOD.

ENDCLASS.
