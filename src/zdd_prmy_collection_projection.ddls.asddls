@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection for pharmacy collection'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZDD_PRMY_COLLECTION_PROJECTION
  //composition of target_data_source_name as _association_name
  as projection on ZDD_PRMY_COLLECTION
{
  key ReceiptId,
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
      ReceiptDate,
      formattedReceiptNo,
      Netram_Sys,
      Plant,
      Company_Code,
      Business_Place,
      Section_Code,
      Netwr,
      CreatedBy,      
      CreateDate
      //    _association_name // Make association public
}
