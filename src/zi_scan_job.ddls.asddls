@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Scan job interface view'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZI_SCAN_JOB as select from zgp9_scan_job
association [0..1] to ZI_TRIGGER_VH             as _Trigger      on $projection.TriggerType      = _Trigger.TriggerId
association [0..1] to ZI_JOB_STAT_VH      as _Status       on $projection.Status           = _Status.StatusId
{
    key scan_job_id as ScanJobId,
    @ObjectModel.text.association: '_Trigger'
    trigger_type as TriggerType,
    _Trigger.Description as TriggerText,
    started_at as StartedAt,
    finished_at as FinishedAt,
    @ObjectModel.text.association: '_Status'
    status as Status,
    _Status.Description as StatusText,
    total_registry as TotalRegistry,
    change_count as ChangeCount,
    new_version_count as NewVersionCount,
    triggered_by as TriggeredBy,
    _Trigger,
    _Status
}
