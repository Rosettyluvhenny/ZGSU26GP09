@EndUserText.label: 'Published Service'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_CE_SERVICE_DEF'
define root custom entity ZC_SERVICEDEFINITION
  with parameters  p_group_id   : /iwfnd/v4_med_group_id           
{
  key ServiceId      : abap.char(80);
      GroupId        : abap.char(80);
      RepositoryId   : abap.char(80);
      ServiceVersion : abap.char(10);
      SystemAlias    : abap.char(40);
}

