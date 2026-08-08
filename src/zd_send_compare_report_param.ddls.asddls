@EndUserText.label: 'Param: Send Compare Email'
define abstract entity ZD_SEND_COMPARE_REPORT_PARAM {
  HtmlContent : abap.string;
  Recipients  : abap.string;
  Subject     : abap.string;
  AttachVersionId : abap.raw(16); 
}
