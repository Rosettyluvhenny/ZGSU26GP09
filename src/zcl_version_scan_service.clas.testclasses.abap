" IMPORTANT - required class-pool declarations:
" Put these TWO SEPARATE statements in "Local Types" / CCDEF of
" ZCL_VERSION_SCAN_SERVICE (not inside its main DEFINITION ... ENDCLASS):
"
"   CLASS ltcl_version_scan_service DEFINITION DEFERRED.
"   CLASS zcl_version_scan_service DEFINITION
"     LOCAL FRIENDS ltcl_version_scan_service.
"
" Keep the actual test class below in the "Test Classes" include.

CLASS ltcl_version_scan_service DEFINITION
  FINAL
  FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    CONSTANTS:
      gc_job_id  TYPE zgp9_scan_job-scan_job_id VALUE '00112233445566778899AABBCCDDEEFF',
      gc_reg_id1 TYPE zgp9_registry-group_id     VALUE '11111111111111111111111111111111',
      gc_reg_id2 TYPE zgp9_registry-group_id     VALUE '22222222222222222222222222222222',
      gc_reg_id3 TYPE zgp9_registry-group_id     VALUE '33333333333333333333333333333333'.

    CLASS-DATA go_sql_environment TYPE REF TO if_osql_test_environment.

    DATA go_cut TYPE REF TO zcl_version_scan_service.

    CLASS-METHODS:
      class_setup,
      class_teardown.

    METHODS:
      setup,
      constructor_stores_job_id FOR TESTING,
      selects_pending_only      FOR TESTING,
      finalizes_completed_job   FOR TESTING.
ENDCLASS.


CLASS ltcl_version_scan_service IMPLEMENTATION.

  METHOD class_setup.
    go_sql_environment = cl_osql_test_environment=>create(
      i_dependency_list = VALUE #(
        ( 'ZGP9_REGISTRY' )
        ( 'ZGP9_SCAN_JOB' ) ) ).
  ENDMETHOD.


  METHOD class_teardown.
    go_sql_environment->destroy( ).
  ENDMETHOD.


  METHOD setup.
    go_sql_environment->clear_doubles( ).
    go_cut = NEW #( iv_scan_job_id = gc_job_id ).
  ENDMETHOD.


  METHOD constructor_stores_job_id.
    cl_abap_unit_assert=>assert_equals(
      act = go_cut->gv_scan_job_id
      exp = gc_job_id
      msg = 'Constructor must retain the supplied scan job ID' ).
  ENDMETHOD.


  METHOD selects_pending_only.
    DATA lt_registry_db TYPE STANDARD TABLE OF zgp9_registry WITH EMPTY KEY.

    lt_registry_db = VALUE #(
      ( group_id   = gc_reg_id1
        group_name = 'Z_SALES_ORDER'
        group_type = zcl_version_scan_service=>gc_group_type_v2
        version_no = '0001'
        status     = zcl_version_scan_service=>gc_status_p )
      ( group_id   = gc_reg_id2
        group_name = 'Z_PRODUCT'
        group_type = zcl_version_scan_service=>gc_group_type_v4
        version_no = '0000'
        status     = zcl_version_scan_service=>gc_status_u )
      ( group_id   = gc_reg_id3
        group_name = 'Z_BUSINESS_PARTNER'
        group_type = zcl_version_scan_service=>gc_group_type_v4
        version_no = '0000'
        status     = zcl_version_scan_service=>gc_status_p ) ).

    go_sql_environment->insert_test_data( lt_registry_db ).

    DATA(lt_actual) = go_cut->select_registry( ).

    cl_abap_unit_assert=>assert_equals(
      act = lines( lt_actual )
      exp = 2
      msg = 'Only pending registries must be selected' ).

    READ TABLE lt_actual
      WITH TABLE KEY GroupId = gc_reg_id1
      TRANSPORTING NO FIELDS.
    cl_abap_unit_assert=>assert_subrc(
      exp = 0
      msg = 'Pending V2 registry is missing' ).

    READ TABLE lt_actual
      WITH TABLE KEY GroupId = gc_reg_id3
      TRANSPORTING NO FIELDS.
    cl_abap_unit_assert=>assert_subrc(
      exp = 0
      msg = 'Pending V4 registry is missing' ).

    READ TABLE lt_actual
      WITH TABLE KEY GroupId = gc_reg_id2
      TRANSPORTING NO FIELDS.
    cl_abap_unit_assert=>assert_subrc(
      exp = 4
      msg = 'Unpublished registry must not be selected' ).
  ENDMETHOD.


  METHOD finalizes_completed_job.
    DATA lt_scan_jobs TYPE STANDARD TABLE OF zgp9_scan_job WITH EMPTY KEY.
    lt_scan_jobs = VALUE #(
      ( scan_job_id = gc_job_id
        status      = zcl_version_scan_service=>gc_job_status_running ) ).
    go_sql_environment->insert_test_data( lt_scan_jobs ).

    go_cut->gt_registry = VALUE #(
      ( GroupId = gc_reg_id1 GroupName = 'SERVICE_1'
        GroupType = zcl_version_scan_service=>gc_group_type_v2
        VersionNo = '0001' Status = zcl_version_scan_service=>gc_status_p )
      ( GroupId = gc_reg_id2 GroupName = 'SERVICE_2'
        GroupType = zcl_version_scan_service=>gc_group_type_v4
        VersionNo = '0000' Status = zcl_version_scan_service=>gc_status_p )
      ( GroupId = gc_reg_id3 GroupName = 'SERVICE_3'
        GroupType = zcl_version_scan_service=>gc_group_type_v4
        VersionNo = '0000' Status = zcl_version_scan_service=>gc_status_p ) ).

    go_cut->gt_generateVersion = VALUE #(
      ( GroupId = gc_reg_id1 GroupName = 'SERVICE_1'
        GroupType = zcl_version_scan_service=>gc_group_type_v2
        VersionNo = '0001' Status = zcl_version_scan_service=>gc_status_p )
      ( GroupId = gc_reg_id2 GroupName = 'SERVICE_2'
        GroupType = zcl_version_scan_service=>gc_group_type_v4
        VersionNo = '0000' Status = zcl_version_scan_service=>gc_status_p ) ).

    go_cut->gv_change_count      = 1.
    go_cut->gv_new_version_count = 1.

    go_cut->finalize_scan_job(
      zcl_version_scan_service=>gc_job_status_completed ).

    SELECT SINGLE *
      FROM zgp9_scan_job
      WHERE scan_job_id = @gc_job_id
      INTO @DATA(ls_actual).

    cl_abap_unit_assert=>assert_subrc(
      exp = 0
      msg = 'The scan job row must still exist' ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_actual-status
      exp = zcl_version_scan_service=>gc_job_status_completed
      msg = 'Scan job must be marked as completed' ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_actual-total_registry
      exp = 3
      msg = 'Total registry count is incorrect' ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_actual-change_count
      exp = 1
      msg = 'Changed registry count is incorrect' ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_actual-new_version_count
      exp = 1
      msg = 'New version count is incorrect' ).

    cl_abap_unit_assert=>assert_not_initial(
      act = ls_actual-finished_at
      msg = 'Finish timestamp must be populated' ).
  ENDMETHOD.

ENDCLASS.
