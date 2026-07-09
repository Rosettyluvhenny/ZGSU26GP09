@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'OData Structural Analysis'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZC_VRS_DETAIL
  as projection on ZI_VRS_DETAIL
{
  key DetailId,
      VersionId,
      ServiceDefId,
      GroupId,
      ServiceHash,
       LastChangeAt,
      /* Associations */
      _Version  : redirected to parent ZC_VERSION,
      _Registry : redirected to ZC_REGISTRY
}
