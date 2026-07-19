@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Scan job projection View'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZC_SCAN_JOB
provider contract transactional_query
 as projection on ZI_SCAN_JOB
{
    key ScanJobId,
    @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_TRIGGER_VH', element: 'Description' } }]
    @ObjectModel.text.element: [ 'TriggerText' ]
    TriggerType,
    TriggerText,
    StartedAt,
    FinishedAt,
    @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_JOB_STAT_VH', element: 'Description' } }]
    @ObjectModel.text.element: [ 'StatusText' ]
    Status,
    StatusText,
    TotalRegistry,
    ChangeCount,
    NewVersionCount,
    TriggeredBy,
    _Trigger,
    _Status
}
