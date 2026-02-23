@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Optical Collection data defination'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZDD_OPT_COLLECTION
  as select from zfi_opt_collect

{
  key advanced_id      as AdvancedId,
  key reg_id           as RegId,
  key billsysid        as BillSysId,
      collection_dept  as CollectionDept,
      branch_id        as BranchId,
      billing_compid   as BillingCompid,
      @Semantics.amount.currencyCode: 'netwr'
      amount_inr       as AmountInr,
      deposit_type     as DepositType,
      billseries_code  as BillseriesCode,
      billseries_name  as BillseriesName,
      paytype          as Paytype,
      crmid            as Crmid,
      uhid             as Uhid,
      patient_name     as PatientName,
      referance_no     as ReferanceNo,
      netwr            as Netwr,
      formattedreceiptno as formattedReceiptNo,
      paymentdate      as PaymentDate,
      netram_sys       as Netram_Sys,
      plant            as Plant,
      company_code     as Company_Code,
      business_place   as Business_Place,
      section_code     as Section_Code,
      created_by       as CreatedBy,
      create_date      as CreateDate
}
