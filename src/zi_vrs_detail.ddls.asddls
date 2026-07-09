@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Metadata snapshot detail'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_VRS_DETAIL as select from zgp9_vrs_detail
    association to parent ZI_VERSION as _Version on $projection.VersionId = _Version.VersionId
    association [0..1] to ZI_REGISTRY as _Registry on $projection.GroupId = _Registry.GroupId
{
    key detail_id as DetailId,
    version_id as VersionId,
    service_def_id as ServiceDefId,
    group_id as GroupId,
    service_hash as ServiceHash,
    metadata_xml as MetadataXml,
    @Semantics.systemDateTime.localInstanceLastChangedAt: true
    last_change_at as LastChangeAt,
    _Registry.Status     as RegistryStatus,
    _Version, 
    _Registry
}
