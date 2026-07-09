@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Metadata snapshot Version'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_VERSION
  as select from zgp9_version
  composition [1..*] of ZI_VRS_DETAIL  as _Detail
  association        to parent ZI_REGISTRY    as _Registry on $projection.GroupId = _Registry.GroupId
  association [0..1] to ZI_TRIGGER_VH  as _Trigger         on $projection.TriggerType = _Trigger.TriggerId
  association [0..1] to ZI_VRS_STAT_VH as _Status          on $projection.Status = _Status.StatusId
{
  key version_id           as VersionId,
      group_id             as GroupId,
      version_no           as VersionNo,
      group_hash           as GroupHash,
      @ObjectModel.text.association: '_Status'
      status               as Status,
      _Status.Description  as StatusText,
      @Semantics.user.createdBy: true
      created_by           as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at           as CreatedAt,
      @ObjectModel.text.association: '_Trigger'
      trigger_type         as TriggerType,
      _Trigger.Description as TriggerText,
      _Registry.Status     as RegistryStatus,
      latest_version       as LatestVersion,
    
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      last_change_at       as LastChangeAt,
      _Registry,
      _Trigger,
      _Detail,
      _Status
}
