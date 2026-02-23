@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection for Hospital collection'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZDD_HSTP_COLLECTION_PROJECTION
  as projection on ZDD_HSTP_COLLECTION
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
      ReceiptNumber,
      SalesInvoiceNo,
      SalesInvoiceDate,
      RefundNo,
      RefundDate,
      Paytype,
      Crmid,
      Uhid,
      PatientName,
      ReferanceNo,
      Netwr,
      PaymentDate,
      Netram_Sys,
      Plant,
      Company_Code,
      Business_Place,
      Section_Code,
      CreateDate,
      CreatedBy


}
