@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Deep structure for hospital Billing Item'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_BILL_ITEM_UNMANAE
  as select from zfibill_netram
  association to parent ZI_BILL_HEADER_UNMANAGE as _header on $projection.BillDate = _header.BillDate
  //composition of target_data_source_name as _association_name
{

  key     billdetailid         as BillDetailId,
  key     bill_id              as BillId,
          bill_date            as BillDate,
          bill_sys_id          as BillSysId,
          service_code         as ServiceCode,
          branch_id            as BranchId,
          branch_name          as BranchName,
          region               as Region,
          //
          bill_no              as BillNo,
          crm_id               as CrmId,
          reg_id               as RegId,
          first_name           as FirstName,
          last_name            as LastName,
          mobile_no            as MobileNo,
          sex                  as Sex,
          age_year             as AgeYear,
          dob                  as Dob,
          doctor_name          as DoctorName,
          ref_type             as RefType,
          referred_by_name     as ReferredByName,
          party_name           as PartyName,
          party_subcategory    as PartySubcategory,
          party_type           as PartyType,
          billing_head         as BillingHead,
          discount_reason      as DiscountReason,
          dept_name            as DeptName,
          category_name        as CategoryName,
          unit_field           as UnitField,
          @Semantics.quantity.unitOfMeasure: 'UnitField'
          qty                  as Qty,
          @Semantics.amount.currencyCode: 'NETWR'
          rate                 as Rate,
          @Semantics.amount.currencyCode: 'NETWR'
          discount             as Discount,
          @Semantics.amount.currencyCode: 'netwr'
          netamt               as NetAmt,
          @Semantics.amount.currencyCode: 'netwr'
          bill_totalamount     as Bill_TotalAmount,
          @Semantics.amount.currencyCode: 'netwr'
          bill_discountamount  as Bill_DiscountAmount,
          @Semantics.amount.currencyCode: 'netwr'
          bill_netamount       as Bill_NetAmount,
          @Semantics.amount.currencyCode: 'netwr'
          bill_insuranceamount as Bill_InsuranceAmount,
          @Semantics.amount.currencyCode: 'netwr'
          bill_patientamount   as Bill_PatientAmount,
          service_id           as ServiceId,
          service_name         as ServiceName,
          messgae              as Messgae,
          netram_sys           as Netram_Sys,
          plant                as Plant,
          company_code         as Company_Code,
          business_place       as Business_Place,
          section_code         as Section_Code,
          formattedbillno      as FormattedBillNo,
          uhid                 as UHID,
          businessunit         as BusinessUnit,
          discounttype         as DiscountType,
          created_by           as CreatedBy,
          create_date          as CreateDate,
          netwr                as Netwr,
          _header
          //    _association_name
}
