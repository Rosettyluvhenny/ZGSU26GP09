@EndUserText.label: 'Service Metadata Full XML'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_CE_SERVICE_METADATA_V2'
define custom entity ZC_SERVICEMETADATAFULL_V2
  with parameters
    p_group_id        : char36,
    p_service_version : numc4,
    p_namespace      : char10
{
  key ServiceId     : abap.char(80);
      MetadataXml   : abap.string(0);
      Message : abap.string(0);
}
