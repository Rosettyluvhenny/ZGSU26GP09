@EndUserText.label : 'Parameter for Detail Compare action'
define abstract entity zd_detail_compare_param {
  @EndUserText.label : 'Detail ID to compare against'
  BaseDetailId : sysuuid_x16;
  @EndUserText.label : 'Detail ID to compare against'
  CompareDetailId : sysuuid_x16;
}
