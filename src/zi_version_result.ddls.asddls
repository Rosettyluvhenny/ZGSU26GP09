@EndUserText.label: 'Version Result'

define abstract entity ZI_VERSION_RESULT {
  key VersionId : sysuuid_x16;
  key GroupId   : zgp9_grp_id_de;
  VersionNo     : abap.numc(6);
  GroupHash     : abap.char(64);
  Status         : zgp9_vrs_stat_de;
  CreatedBy     : uname;
  CreatedAt     : timestamp;
  TriggerType   : abap.char(1);
  LatestVersion : xfeld;
}
