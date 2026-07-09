@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Status Value Help'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_VRS_STAT_VH as select from zgp9_vrs_stat
{
    @ObjectModel.text.element: ['Description']
    key status_id as StatusId,
    @Semantics.text: true
    description as Description
}
