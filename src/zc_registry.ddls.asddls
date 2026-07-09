@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'OData Service Registry'
@Metadata.ignorePropagatedAnnotations: true
@Search.searchable: true
define root view entity ZC_REGISTRY
  provider contract transactional_query
  as projection on ZI_REGISTRY
{
      @Search.defaultSearchElement: true
  key GroupId,
      @Search.defaultSearchElement: true
      GroupName,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_GRP_TYPE_VH', element: 'TypeId' } }]
      @ObjectModel.text.element: [ 'GroupTypeText' ]
      GroupType,
      GroupTypeText,
      VersionNo, 
      Status,
      StatusText,
      RegisteredBy,
      RegisteredAt,
      LastChangeAt,
      TotalLastChangeAt,
      Description,
      /* Associations */
      _GroupType,
      _Status,
      _Version: redirected to composition child ZC_VERSION,
      _Detail: redirected to ZC_VRS_DETAIL
}
