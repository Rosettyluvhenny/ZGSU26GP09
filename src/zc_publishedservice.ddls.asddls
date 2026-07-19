@EndUserText.label: 'Published Service'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_CE_PUBLISHED_SERVICE'
define root custom entity ZC_PublishedService
{
  key ServiceName  : abap.char(30);
      ODataVersion : abap.char(2);
      Version      : abap.char(4);
      CreatedBy    : uname;
      CreatedAt    : tzntstmps;
      ChangedAt    : tzntstmps;
}
