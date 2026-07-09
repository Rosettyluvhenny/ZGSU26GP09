@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Trigger Type Value Help'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_TRGR_TYPE_VH as select from zgp9_grp_type
{
    @ObjectModel.text.element: ['Description']
    key type_id as TypeId,
    @Semantics.text: true
    description as Description
}
