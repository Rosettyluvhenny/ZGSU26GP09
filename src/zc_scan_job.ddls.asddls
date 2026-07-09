@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Scan job projection View'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZC_SCAN_JOB
provider contract transactional_query
 as projection on ZI_SCAN_JOB
{
    key ScanJobId,
    TriggerType,
    StartedAt,
    FinishedAt,
    Status,
    TotalRegistry,
    ChangeCount,
    NewVersionCount,
    TriggeredBy
}
