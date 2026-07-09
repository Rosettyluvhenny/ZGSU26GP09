CLASS zcl_permission_service DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_permission,
           permission TYPE string,
      END OF ty_permission,
      tt_permission TYPE STANDARD TABLE OF ty_permission WITH EMPTY KEY.

    CLASS-METHODS get_permissions
      RETURNING VALUE(rt_permission) TYPE tt_permission.

  PRIVATE SECTION.

    CONSTANTS:
      gc_registry_read     TYPE string VALUE 'Registry.Read',
      gc_registry_create   TYPE string VALUE 'Registry.Create',
      gc_registry_update   TYPE string VALUE  'Registry.Update',
      gc_version_generate  TYPE string VALUE  'Version.Generate',
      gc_version_compare   TYPE string VALUE  'Version.Compare',
      gc_scanjob_execute   TYPE string VALUE  'ScanJob.Execute'.

    TYPES:
      BEGIN OF ty_mapping,
        permission TYPE string,
        actvt      TYPE activ_auth,
        action     TYPE ZREG_GSU26GP9_ACTION_DE,
      END OF ty_mapping,
      tt_mapping TYPE STANDARD TABLE OF ty_mapping WITH EMPTY KEY.

    CLASS-METHODS build_mapping
      RETURNING VALUE(rt_mapping) TYPE tt_mapping.

ENDCLASS.



CLASS zcl_permission_service IMPLEMENTATION.

  METHOD build_mapping.

    rt_mapping = VALUE #(
      (
        permission = gc_registry_read
        actvt       = '03'
      )
      (
        permission = gc_registry_create
        actvt       = '01'
      )
      (
        permission = gc_registry_update
        actvt       = '02'
      )
      (
        permission = gc_version_generate
        actvt       = '16'
        action      = 'GEN_VRS'
      )

      (
        permission = gc_version_compare
        actvt       = '03'
      )
      (
        permission = gc_scanjob_execute
        actvt       = '16'
        action      = 'RUN_JOB'
      )
    ).

  ENDMETHOD.



  METHOD get_permissions.

    DATA(lt_mapping) = build_mapping( ).

    LOOP AT lt_mapping INTO DATA(ls_mapping).

      IF ls_mapping-action IS INITIAL.

        AUTHORITY-CHECK OBJECT 'Z_REGISTRY'
          ID 'ACTVT' FIELD ls_mapping-actvt.

      ELSE.

        AUTHORITY-CHECK OBJECT 'Z_REGISTRY'
          ID 'ACTVT'      FIELD ls_mapping-actvt
          ID 'ZGP9ACTION' FIELD ls_mapping-action.

      ENDIF.

      IF sy-subrc = 0.

        APPEND VALUE #(
          permission = ls_mapping-permission
        ) TO rt_permission.

      ENDIF.

    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
