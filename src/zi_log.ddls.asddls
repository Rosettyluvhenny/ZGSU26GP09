@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Audit Log'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_LOG
  as select from zgp9_log

{
  key log_id         as LogId,
      action_type    as ActionType,
      actor          as Actor,
      @Semantics.systemDateTime.createdAt: true
      action_at      as ActionAt,
      ip_address     as IpAddress,
      remarks        as Remarks,
      log_result     as LogResult,
      object_id      as ObjectId,
      object_id_type as objectIdType,
      job_id as JobId
}
