@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'OData Service Registry Interface View'
@ObjectModel.writeActivePersistence: 'ZGP9_REGISTRY'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZI_REGISTRY as select from zgp9_registry
  composition [0..*] of ZI_VERSION as _Version
  association [0..1] to ZI_GRP_TYPE_VH as _GroupType on $projection.GroupType = _GroupType.TypeId
  association [0..1] to ZI_GRP_STAT_VH             as _Status      on $projection.Status      = _Status.StatusId
  association [0..*] to ZI_VRS_DETAIL as _Detail on $projection.GroupId = _Detail.GroupId
{
    key group_id as GroupId,
    group_name as GroupName,   
     @ObjectModel.text.association: '_GroupType' 
    group_type as GroupType, 
    _GroupType.Description as GroupTypeText,
    version_no as VersionNo,
    @ObjectModel.text.association: '_Status'
    status as Status,
    _Status.Description as StatusText,
     @Semantics.user.createdBy: true
    registered_by as RegisteredBy,
    @Semantics.systemDateTime.createdAt: true
    registered_at as RegisteredAt,
    @Semantics.systemDateTime.localInstanceLastChangedAt: true
    last_change_at as LastChangeAt,
    @Semantics.systemDateTime.lastChangedAt: true
    total_last_change_at as TotalLastChangeAt,
    description as Description,
    namespace as Namespace,
    _Status,
    _GroupType,
    _Version,
    _Detail
}
