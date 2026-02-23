@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Data defination for Pharmacy collection'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZDD_PRMY_COLLECTION
  as select from zfi_prmy_collect

{

  key receipt_id      as ReceiptId,
  key reg_id          as RegId,
  key billsysid       as BillSysId,
      collection_dept as CollectionDept,
      branch_id       as BranchId,
      billing_compid  as BillingCompid,
      @Semantics.amount.currencyCode: 'NETWR'
      amount_inr      as AmountInr,
      deposit_type    as DepositType,
      billseries_code as BillseriesCode,
      billseries_name as BillseriesName,
      paytype         as Paytype,
      crmid           as Crmid,
      uhid            as Uhid,
      patient_name    as PatientName,
      referance_no    as ReferanceNo,
      receiptdate     as ReceiptDate,
      formattedreceiptno as formattedReceiptNo,
      netram_sys      as Netram_Sys,
      plant           as Plant,
      company_code    as Company_Code,
      business_place  as Business_Place,
      section_code    as Section_Code,
      netwr           as Netwr,
      created_by     as CreatedBy,      
      create_date     as CreateDate 
}
