@EndUserText.label: 'Published Service'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_CE_PUBLISHED_SERVICE'
define custom entity ZI_PublishedService
{
  key ServiceName     : abap.char(80);
  key BindingName      : abap.char(80); 
      Description      : abap.char(255);
      ODataVersion     : abap.char(2);
      BindingType      : abap.char(10);
      Version          : abap.char(4);

//      _MetadataStream  : redirected to composition child ZI_ServiceMetadata;
}
