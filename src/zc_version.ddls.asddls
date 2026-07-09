@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Consumption View - Version'
@Metadata.ignorePropagatedAnnotations: true
@Search.searchable: true
define view entity ZC_VERSION
  as projection on ZI_VERSION
{
    @Search.defaultSearchElement: true
    key VersionId,
    @Search.defaultSearchElement: true
    GroupId,
    VersionNo,
    GroupHash,
    @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_VRS_STAT_VH', element: 'StatusId' } }]
    Status,
    StatusText,
    CreatedBy,
    CreatedAt,
    @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_TRGR_TYPE_VH', element: 'TypeId' } }]
    TriggerType,
    TriggerText,
    LatestVersion,
    LastChangeAt,
    /* Associations */
    _Detail: redirected to composition child ZC_VRS_DETAIL,
    _Registry: redirected to parent ZC_REGISTRY,
    _Status,
    _Trigger
}
