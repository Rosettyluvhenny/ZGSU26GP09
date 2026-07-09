@EndUserText.label: 'Parameter for Send Compare Report Action'
define abstract entity ZD_SEND_COMPARE_REPORT_PARAM {
  htmlContent : abap.string(0);
  recipients  : abap.string(0);
  subject     : abap.char(255);
}
