CLASS zcl_gzip_helper DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CLASS-METHODS xml_to_gzip
      IMPORTING iv_xml         TYPE string
      RETURNING VALUE(rv_gzip) TYPE xstring
      RAISING   zcx_gsu26gp9.

    CLASS-METHODS gzip_to_xml
      IMPORTING iv_gzip      TYPE xstring
      RETURNING VALUE(rv_xml) TYPE string
      RAISING   zcx_gsu26gp9.

ENDCLASS.



CLASS zcl_gzip_helper IMPLEMENTATION.

  METHOD xml_to_gzip.

    DATA lv_raw TYPE xstring.

    TRY.
        lv_raw = cl_abap_codepage=>convert_to(
                    source   = iv_xml
                    codepage = 'UTF-8' ).

      CATCH cx_parameter_invalid_range
            cx_sy_codepage_converter_init
            cx_sy_conversion_codepage.

        zcx_gsu26gp9=>raise_gzip_failed(
          iv_direction = |XML to gzip|
          iv_context   = |gzip fail|
        ).

    ENDTRY.

    cl_abap_gzip=>compress_binary(
      EXPORTING
        raw_in = lv_raw
      IMPORTING
        gzip_out = rv_gzip ).

  ENDMETHOD.



  METHOD gzip_to_xml.

    DATA lv_raw TYPE xstring.

    cl_abap_gzip=>decompress_binary(
      EXPORTING
        gzip_in = iv_gzip
      IMPORTING
        raw_out = lv_raw ).

    TRY.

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
