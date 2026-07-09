REPORT zgsu26_quick_compare_test.

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME.
  PARAMETERS: p_odata  TYPE char2 DEFAULT 'V2'.
  PARAMETERS: p_show_u TYPE abap_bool AS CHECKBOX DEFAULT abap_false.
SELECTION-SCREEN END OF BLOCK b1.

START-OF-SELECTION.

  " ── 1. Dữ liệu XML Base (Metadata ban đầu) ──────────────────────────
  DATA lv_base_xml TYPE string.
  lv_base_xml =
    `<?xml version="2.0" encoding="utf-8"?>` &&
    `<edmx:Edmx Version="2.0" xmlns:edmx="http://schemas.microsoft.com/ado/2007/06/edmx">` &&
    `  <edmx:DataServices m:DataServiceVersion="4.0" xmlns:m="http://schemas.microsoft.com/ado/2007/08/dataservices/metadata">` &&
    `    <Schema Namespace="ZTEST_SRV" xmlns="http://schemas.microsoft.com/ado/2008/09/edm">` &&
    `      <EntityType Name="Product">` &&
    `        <Key>` &&
    `          <PropertyRef Name="ProductID" />` &&
    `        </Key>` &&
    `        <Property Name="ProductID" Type="Edm.String" Nullable="false" MaxLength="20" />` &&
    `        <Property Name="Name" Type="Edm.String" Nullable="false" MaxLength="100" />` &&
    `        <Property Name="Description" Type="Edm.String" Nullable="false" MaxLength="255" />` &&
    `        <Property Name="Price" Type="Edm.Decimal" Nullable="false" Precision="15" Scale="2" />` &&
    `        <Property Name="CreatedAt" Type="Edm.DateTime" Nullable="false" />` &&
    `        <!-- OldNote: sẽ đổi tên thành NewNote (renamed) -->` &&
    `        <Property Name="OldNote" Type="Edm.String" Nullable="true" MaxLength="80" />` &&
    `        <!-- Category: sẽ đổi từ NavigationProperty thành Property (type_changed) -->` &&
    `        <NavigationProperty Name="Category" Relationship="ZTEST_SRV.Product_Category" FromRole="Product" ToRole="Category" />` &&
    `      </EntityType>` &&
    `      <EntityType Name="Category">` &&
    `        <Key>` &&
    `          <PropertyRef Name="CategoryID" />` &&
    `        </Key>` &&
    `        <Property Name="CategoryID" Type="Edm.String" Nullable="false" MaxLength="10" />` &&
    `        <Property Name="CategoryName" Type="Edm.String" Nullable="false" MaxLength="50" />` &&
    `      </EntityType>` &&
    `      <EntityContainer Name="ZTEST_SRV_Entities" m:IsDefaultEntityContainer="true">` &&
    `        <EntitySet Name="Products" EntityType="ZTEST_SRV.Product" />` &&
    `        <EntitySet Name="Categories" EntityType="ZTEST_SRV.Category" />` &&
    `      </EntityContainer>` &&
    `    </Schema>` &&
    `  </edmx:DataServices>` &&
    `</edmx:Edmx>`.

  " ── 2. Dữ liệu XML Compare (Metadata thay đổi sau đó) ───────────────
  DATA lv_cmp_xml TYPE string.
  lv_cmp_xml =
    `<?xml version="1.0" encoding="utf-8"?>` &&
    `<edmx:Edmx Version="1.0" xmlns:edmx="http://schemas.microsoft.com/ado/2007/06/edmx">` &&
    `  <edmx:DataServices m:DataServiceVersion="2.0" xmlns:m="http://schemas.microsoft.com/ado/2007/08/dataservices/metadata">` &&
    `    <Schema Namespace="ZTEST_SRV" xmlns="http://schemas.microsoft.com/ado/2008/09/edm">` &&
    `      <EntityType Name="Product">` &&
    `        <Key>` &&
    `          <PropertyRef Name="ProductID" />` &&
    `        </Key>` &&
    `        <!-- ProductID: changed (MaxLength 20 -> 10) -->` &&
    `        <Property Name="ProductID" Type="Edm.String" Nullable="false" MaxLength="10" />` &&
    `        <!-- Description và Name: moved (đổi thứ tự vị trí, giữ nguyên các thuộc tính khác) -->` &&
    `        <Property Name="Description" Type="Edm.String" Nullable="false" MaxLength="255" />` &&
    `        <Property Name="Name" Type="Edm.String" Nullable="false" MaxLength="100" />` &&
    `        <!-- (Price và CreatedAt bị removed) -->` &&
    `        <!-- NewProperty: added (thêm mới) -->` &&
    `        <Property Name="NewProperty" Type="Edm.String" Nullable="true" />` &&
    `        <!-- NewNote: renamed (đổi tên từ OldNote, cùng ntype và cấu trúc) -->` &&
    `        <Property Name="NewNote" Type="Edm.String" Nullable="true" MaxLength="80" />` &&
    `        <!-- Category: type_changed (đổi sang Property) -->` &&
    `        <Property Name="Category" Type="Edm.String" Nullable="true" />` &&
    `      </EntityType>` &&
    `      <EntityType Name="Category">` &&
    `        <Key>` &&
    `          <PropertyRef Name="CategoryID" />` &&
    `        </Key>` &&
    `        <Property Name="CategoryID" Type="Edm.String" Nullable="false" MaxLength="10" />` &&
    `        <Property Name="CategoryName" Type="Edm.String" Nullable="false" MaxLength="50" />` &&
    `      </EntityType>` &&
    `      <EntityContainer Name="ZTEST_SRV_Entities" m:IsDefaultEntityContainer="true">` &&
    `        <EntitySet Name="Products" EntityType="ZTEST_SRV.Product" />` &&
    `        <EntitySet Name="Categories" EntityType="ZTEST_SRV.Category" />` &&
    `      </EntityContainer>` &&
    `    </Schema>` &&
    `  </edmx:DataServices>` &&
    `</edmx:Edmx>`.

  " ── 3. Thực hiện so sánh qua class ──────────────────────────────────
  WRITE: / 'Đang chạy so sánh dữ liệu XML...'.

  DATA(ls_result) = zcl_gsu26_metadata_comparator=>compare(
    iv_base_xml      = lv_base_xml
    iv_compare_xml   = lv_cmp_xml
    iv_base_id       = 'HARDCODED_BASE_V1'
    iv_compare_id    = 'HARDCODED_COMP_V2'
    iv_odata_version = CONV string( p_odata ) ).

  " ── 4. In kết quả trực quan ─────────────────────────────────────────
  zcl_gsu26_metadata_comparator=>print(
    is_result         = ls_result
    iv_show_unchanged = p_show_u ).

  " ── 5. Kiểm thử tự động từng test case (Verify Assertions) ──────────
  WRITE: /.
  WRITE: / '┌─ Automated Test Verification ─────────────────────────────────'.

  DATA lv_pass TYPE abap_bool.

  " Test case 1: Added
  lv_pass = abap_false.
  READ TABLE ls_result-struct_diff WITH KEY name = 'Product/NewProperty' status = 'added' TRANSPORTING NO FIELDS.
  IF sy-subrc = 0 AND ls_result-added = 1.
    lv_pass = abap_true.
  ENDIF.
  PERFORM verify_test_case USING '1. [Added] - Thêm mới Product/NewProperty' lv_pass.

  " Test case 2: Removed
  lv_pass = abap_false.
  READ TABLE ls_result-struct_diff WITH KEY name = 'Product/Price' status = 'removed' TRANSPORTING NO FIELDS.
  IF sy-subrc = 0.
    READ TABLE ls_result-struct_diff WITH KEY name = 'Product/CreatedAt' status = 'removed' TRANSPORTING NO FIELDS.
    IF sy-subrc = 0 AND ls_result-removed = 2.
      lv_pass = abap_true.
    ENDIF.
  ENDIF.
  PERFORM verify_test_case USING '2. [Removed] - Xóa Price & CreatedAt' lv_pass.

  " Test case 3: Changed
  lv_pass = abap_false.
  READ TABLE ls_result-struct_diff WITH KEY name = 'Product/ProductID' status = 'changed' TRANSPORTING NO FIELDS.
  IF sy-subrc = 0 AND ls_result-changed = 1.
    lv_pass = abap_true.
  ENDIF.
  PERFORM verify_test_case USING '3. [Changed] - Sửa MaxLength ProductID' lv_pass.

  " Test case 4: Moved
  lv_pass = abap_false.
  READ TABLE ls_result-struct_diff WITH KEY name = 'Product/Name' status = 'moved' TRANSPORTING NO FIELDS.
  IF sy-subrc = 0.
    READ TABLE ls_result-struct_diff WITH KEY name = 'Product/Description' status = 'moved' TRANSPORTING NO FIELDS.
    IF sy-subrc = 0 AND ls_result-moved = 2.
      lv_pass = abap_true.
    ENDIF.
  ENDIF.
  PERFORM verify_test_case USING '4. [Moved] - Đổi vị trí Name & Description' lv_pass.

  " Test case 5: Renamed
  lv_pass = abap_false.
  READ TABLE ls_result-struct_diff WITH KEY name = 'Product/OldNote' status = 'renamed' TRANSPORTING NO FIELDS.
  IF sy-subrc = 0.
    READ TABLE ls_result-struct_diff WITH KEY name = 'Product/NewNote' status = 'renamed' TRANSPORTING NO FIELDS.
    IF sy-subrc = 0 AND ls_result-renamed = 2.
      lv_pass = abap_true.
    ENDIF.
  ENDIF.
  PERFORM verify_test_case USING '5. [Renamed] - Đổi tên OldNote -> NewNote' lv_pass.

  " Test case 6: Type changed
  lv_pass = abap_false.
  READ TABLE ls_result-struct_diff WITH KEY name = 'Product/Category' status = 'type_changed' TRANSPORTING NO FIELDS.
  IF sy-subrc = 0 AND ls_result-type_changed = 1.
    lv_pass = abap_true.
  ENDIF.
  PERFORM verify_test_case USING '6. [Type Changed] - Đổi kiểu node Category' lv_pass.

  WRITE: / '└─────────────────────────────────────────────────────────────'.

*----------------------------------------------------------------------*
*  Form verify_test_case
*----------------------------------------------------------------------*
FORM verify_test_case USING iv_desc TYPE string iv_pass TYPE abap_bool.
  IF iv_pass = abap_true.
    WRITE: / '│  [PASS] ', iv_desc.
  ELSE.
    WRITE: / '│  [FAIL] ', iv_desc.
  ENDIF.
ENDFORM.
