@EndUserText.label : 'Parameter for Detail Compare action'
define abstract entity ZD_VRS_COMPARE_PARAM {
  @EndUserText.label : 'Version ID to compare'
  BaseVrsId : sysuuid_x16;
  @EndUserText.label : 'Version ID to compare against'
  CompareVrsId : sysuuid_x16;
}
