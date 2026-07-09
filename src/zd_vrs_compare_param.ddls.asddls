@EndUserText.label : 'Parameter for Detail Compare action'
define abstract entity ZD_VRS_COMPARE_PARAM {
  @EndUserText.label : 'Version ID to compare'
  base_vrs_id : sysuuid_x16;
  @EndUserText.label : 'Version ID to compare against'
  compare_vrs_id : sysuuid_x16;
}
