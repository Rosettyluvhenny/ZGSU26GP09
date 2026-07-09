@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'value help interface for group status'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_GRP_STAT_VH as select from zgp9_grp_stat
{
      @ObjectModel.text.element: ['Description']
    key status_id as StatusId,
     @Semantics.text: true
    description as Description
}
