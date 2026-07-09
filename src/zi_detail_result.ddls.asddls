@EndUserText.label: 'Detail result'
define abstract entity ZI_DETAIL_RESULT
{
  key VersionId        : sysuuid_x16;
      ServiceDefId     : abap.char(30);
      GroupId          : zgp9_grp_id_de;
      ServiceHash      : abap.char(64);
      MetadataXml      : abap.rawstring(0);
}
