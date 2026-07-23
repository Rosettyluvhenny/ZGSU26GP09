@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Trigger Type Value Help'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_LOG_ACT_TYPE_VH as select from zgp9_action
{
    @ObjectModel.text.element: ['Description']
    key action_id as ActionId,
    @Semantics.text: true
    description as Description
}
