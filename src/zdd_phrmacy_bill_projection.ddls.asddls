@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection View Phrmacy Billing Netram'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZDD_Phrmacy_bill_projection
  as projection on ZDD_Phrmacy_bill
{
  key   PkDetailid,
  key   BillSysId,
  key   FkBillid,
        BIllingCompanyId,
        FkBranchid,
        Branchname,
        BillingCompanyName,
        Region,
        Billdate,
        Billno,
        Crmid,
        PkRegid,
        Patientname,
        Mobileno,
        Doctorname,
        Consumetype,
        Salestype,
        PartyId,
        PartyName,
        PkItemid,
        Itemname,
        SAPItemCode,
        Batchid,
        Batchno,
        Barcode,
        Iolmodel,
        Iolpower,
        Expdate,
        UnitField,
        CukyField,
        @Semantics.quantity.unitOfMeasure: 'UnitField'
        Qty,
        @Semantics.amount.currencyCode: 'CukyField'
        Mrp,
        @Semantics.amount.currencyCode: 'CukyField'
        Bill_TotalAmount,
        @Semantics.amount.currencyCode: 'CukyField'
        Bill_Discount,
        @Semantics.amount.currencyCode: 'CukyField'
        Bill_GSTAmount,
        @Semantics.amount.currencyCode: 'CukyField'
        Bill_NetAmount,
        @Semantics.amount.currencyCode: 'CukyField'
        Bill_TotalPaid,
        @Semantics.amount.currencyCode: 'CukyField'
        Discountamount,
        @Semantics.amount.currencyCode: 'CukyField'
        Taxamount,
        @Semantics.amount.currencyCode: 'CukyField'
        Netvalue,
        FormattedBillNo,
        UHID,
        ItemCode,
        HSNCODE,
        @Semantics.amount.currencyCode: 'CukyField'
        GSTRate,
        @Semantics.amount.currencyCode: 'CukyField'
        CGST,
        @Semantics.amount.currencyCode: 'CukyField'
        SGST,
        @Semantics.amount.currencyCode: 'CukyField'
        IGST,
        @Semantics.amount.currencyCode: 'CukyField'
        TotalGST,
        SalesInvoiceType,
        B2BBillingCompanyAddressId,
        B2BCompanyId,
        B2BBranchId,
        B2BDeptId,
        B2BStoreName,
        B2BBranchCode,
        B2BBranchName,
        B2BBillingCompanyName,
        InorganicBranchName,
        InorganicCompanyName,
        BusinessUnit,
        Netram_Sys,
        Plant,
        Company_Code,
        ToCompanyCode,
        ToPlant,
        Business_Place,
        Section_Code,
        CreatedBy,
        CreateDate
}
