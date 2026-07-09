CLASS zcl_base64_helper DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CLASS-METHODS xml_to_base64
      IMPORTING iv_xml           TYPE string
      RETURNING VALUE(rv_base64) TYPE xstring
      RAISING   cx_sy_conversion_codepage.

    CLASS-METHODS base64_to_xml
      IMPORTING iv_base64     TYPE xstring
      RETURNING VALUE(rv_xml) TYPE string
      RAISING   cx_sy_conversion_codepage.

ENDCLASS.


CLASS zcl_base64_helper IMPLEMENTATION.

  METHOD xml_to_base64.
    " string XML → xstring raw (UTF-8)
    TRY.
        DATA(lv_raw) = cl_abap_codepage=>convert_to(
                         source   = iv_xml
                         codepage = 'UTF-8' ).
      CATCH cx_parameter_invalid_range
            cx_sy_codepage_converter_init
            cx_sy_conversion_codepage.
        RAISE EXCEPTION NEW cx_sy_conversion_codepage( ).
    ENDTRY.

    "xstring raw → string base64
    DATA(lv_base64_str) = cl_http_utility=>encode_x_base64( lv_raw ).

    " String base64 → xstring (for rawstring DB field)
    TRY.
        rv_base64 = cl_abap_codepage=>convert_to(
                      source   = lv_base64_str
                      codepage = 'UTF-8' ).
      CATCH cx_parameter_invalid_range
            cx_sy_codepage_converter_init
            cx_sy_conversion_codepage.
        RAISE EXCEPTION NEW cx_sy_conversion_codepage( ).
    ENDTRY.
  ENDMETHOD.


  METHOD base64_to_xml.
    "xstring base64 → string base64
    TRY.
        DATA(lv_base64_str) = cl_abap_codepage=>convert_from(
                                source   = iv_base64
                                codepage = 'UTF-8' ).
      CATCH cx_parameter_invalid_range
            cx_sy_codepage_converter_init
            cx_sy_conversion_codepage.
        RAISE EXCEPTION NEW cx_sy_conversion_codepage( ).
    ENDTRY.

    " string base64 → xstring raw
    DATA(lv_raw) = cl_http_utility=>decode_x_base64( lv_base64_str ).

    IF lv_raw IS INITIAL.
      RAISE EXCEPTION NEW cx_sy_conversion_codepage( ).
    ENDIF.

    "xstring raw → string XML (UTF-8)
    TRY.
        rv_xml = cl_abap_codepage=>convert_from(
                   source   = lv_raw
                   codepage = 'UTF-8' ).
      CATCH cx_parameter_invalid_range
            cx_sy_codepage_converter_init
            cx_sy_conversion_codepage.
        RAISE EXCEPTION NEW cx_sy_conversion_codepage( ).
    ENDTRY.
  ENDMETHOD.

  ENDCLASS.

