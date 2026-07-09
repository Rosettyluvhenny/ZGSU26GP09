@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Scan job interface view'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZI_SCAN_JOB as select from zgp9_scan_job
{
    key scan_job_id as ScanJobId,
    trigger_type as TriggerType,
    started_at as StartedAt,
    finished_at as FinishedAt,
    status as Status,
    total_registry as TotalRegistry,
    change_count as ChangeCount,
    new_version_count as NewVersionCount,
    triggered_by as TriggeredBy
}
