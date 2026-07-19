@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'Job status value help'
define view entity ZI_JOB_STAT_VH as select from zgp9_job_stat
{
    @ObjectModel.text.element: ['Description']
    key status_id as StatusId,
    @Semantics.text: true
    description as Description
}
