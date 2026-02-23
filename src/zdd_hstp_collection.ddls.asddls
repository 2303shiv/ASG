@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Data Defination for Hospital Collection'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZDD_HSTP_COLLECTION
  as select from zfi_hstp_collect

{
  key receipt_id      as ReceiptId,
  key reg_id          as RegId,
  key bill_sys_id     as BillSysId,
      collection_dept as CollectionDept,
      branch_id       as BranchId,
      billing_compid  as BillingCompid,
      @Semantics.amount.currencyCode: 'NETWR'
      amount_inr      as AmountInr,
      deposit_type    as DepositType,
      billseries_code as BillseriesCode,
      billseries_name as BillseriesName,
      receiptnumber   as ReceiptNumber,
      salesinvoiceno  as SalesInvoiceNo,
      sales_inv_date  as SalesInvoiceDate,
      refund_no       as RefundNo,
      refund_date     as RefundDate,
      paytype         as Paytype,
      crmid           as Crmid,
      uhid            as Uhid,
      patient_name    as PatientName,
      referance_no    as ReferanceNo,
      netwr           as Netwr,
      paymentdate     as PaymentDate,
      netram_sys      as Netram_Sys,
      plant           as Plant,
      company_code    as Company_Code,
      business_place  as Business_Place,
      section_code    as Section_Code,
      create_date     as CreatedBy,
      create_date     as CreateDate


}
