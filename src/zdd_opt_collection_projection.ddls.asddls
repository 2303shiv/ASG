@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Optical Collection Projection'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZDD_OPT_COLLECTION_PROJECTION
  //  as select from ZDD_OPT_COLLECTION
  as projection on ZDD_OPT_COLLECTION
  //composition of target_data_source_name as _association_name
{
  key AdvancedId,
  key RegId,
  key BillSysId,
      CollectionDept,
      BranchId,
      BillingCompid,
      @Semantics.amount.currencyCode: 'Netwr'
      AmountInr,
      DepositType,
      BillseriesCode,
      BillseriesName,
      Paytype,
      Crmid,
      Uhid,
      PatientName,
      ReferanceNo,
      Netwr,
      formattedReceiptNo,
      PaymentDate,
      Netram_Sys,
      Plant,
      Company_Code,
      Business_Place,
      Section_Code,
      CreatedBy,     
      CreateDate

      //    _association_name // Make association public
}
