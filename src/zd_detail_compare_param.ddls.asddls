@EndUserText.label : 'Parameter for Detail Compare action'
define abstract entity zd_detail_compare_param {
  @EndUserText.label : 'Detail ID to compare against'
  base_detail_id : sysuuid_x16;
  @EndUserText.label : 'Detail ID to compare against'
  compare_detail_id : sysuuid_x16;
}
