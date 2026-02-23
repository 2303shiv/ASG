@AccessControl.authorizationCheck: #NOT_ALLOWED
@EndUserText.label: 'Projection view of billing hospital'
@Metadata.ignorePropagatedAnnotations: true

define root view entity Zbilling_hospital_projection
  as projection on Zbilling_hospital
{
  key     BillDetailId     as BillDetailId,
  key     BillId           as BillId,
  key     BillSysId        as BillSysId,
          ServiceCode      as ServiceCode,
          BranchId         as BranchId,
          BranchName       as BranchName,
          Region           as Region,
          BillDate         as BillDate,
          BillNo           as BillNo,

          CrmId            as CrmId,
          RegId            as RegId,
          FirstName        as FirstName,
          LastName         as LastName,
          MobileNo         as MobileNo,
          Sex              as Sex,
          AgeYear          as AgeYear,
          Dob              as Dob,
          DoctorName       as DoctorName,
          RefType          as RefType,
          ReferredByName   as ReferredByName,
          PartyName        as PartyName,
          PartySubcategory as PartySubcategory,
          PartyType        as PartyType,
          BillingHead      as BillingHead,
          DiscountReason   as DiscountReason,
          DeptName         as DeptName,
          @Semantics.quantity.unitOfMeasure: 'UnitField'
          Qty,
          UnitField,
          @Semantics.amount.currencyCode: 'Netwr'
          Rate,
          Discount,
          NetAmt,
          Bill_TotalAmount,
          Bill_DiscountAmount,
          Bill_NetAmount,
          Bill_InsuranceAmount,
          Bill_PatientAmount,
          @Semantics.currencyCode: true
          Netwr,
          CategoryName     as CategoryName,
          ServiceId        as ServiceId,
          ServiceName      as ServiceName,
          Messgae          as Messgae,
          Netram_Sys       as Netram_Sys,
          Plant            as Plant,
          Company_Code     as Company_Code,
          Business_Place   as Business_Place,
          Section_Code     as Section_Code,
          FormattedBillNo  as FormattedBillNo,
          UHID             as UHID,
          BusinessUnit     as BusinessUnit,
          DiscountType     as DiscountType,
          CreatedBy        as CreatedBy,
          CreateDate       as CreateDate

}
