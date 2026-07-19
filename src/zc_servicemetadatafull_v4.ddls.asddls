@EndUserText.label: 'Service Metadata Full XML'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_CE_SERVICE_METADATA'
define custom entity ZC_SERVICEMETADATAFULL_v4
  with parameters
    p_group_id        : /iwfnd/v4_med_group_id,
    p_service_id      : /iwfnd/v4_med_service_id,
    p_repository_id   : /iwfnd/v4_med_repository_id,
    p_service_version : /iwfnd/v4_med_service_version,
    p_system_alias    :  /iwfnd/defi_system_alias

{
  key ServiceId     : abap.char(80);
      MetadataXml   : abap.string(0);
      Message : abap.string(0);
}
