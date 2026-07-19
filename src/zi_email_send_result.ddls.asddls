@EndUserText.label: 'Result: Send Email'
define abstract entity ZI_EMAIL_SEND_RESULT {
  Success         : abap_boolean;
  Message         : abap.char(500);
  FailedRecip     : abap.char(500);
  RecipientDetail : abap.char(1000);
}
