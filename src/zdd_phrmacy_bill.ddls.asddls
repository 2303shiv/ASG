@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Phrmacy Billing Netram'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZDD_Phrmacy_bill
  as select from zfi_phrmacy_bill
{
  key   pk_detailid                as PkDetailid,
  key   billsysid                  as BillSysId,
  key   fk_billid                  as FkBillid,
        billingcompanyid           as BIllingCompanyId,
        fk_branchid                as FkBranchid,
        branchname                 as Branchname,
        billingcompanyname         as BillingCompanyName,
        region                     as Region,
        billdate                   as Billdate,
        billno                     as Billno,
        crmid                      as Crmid,
        pk_regid                   as PkRegid,
        patientname                as Patientname,
        mobileno                   as Mobileno,
        doctorname                 as Doctorname,
        consumetype                as Consumetype,
        salestype                  as Salestype,
        partyid                    as PartyId,
        party_name                 as PartyName,
        pk_itemid                  as PkItemid,
        itemname                   as Itemname,
        sapitem_code               as SAPItemCode,
        batchid                    as Batchid,
        batchno                    as Batchno,
        barcode                    as Barcode,
        iolmodel                   as Iolmodel,
        iolpower                   as Iolpower,
        expdate                    as Expdate,
        unit_field                 as UnitField,
        cuky_field                 as CukyField,
        @Semantics.quantity.unitOfMeasure: 'UnitField'
        qty                        as Qty,
        @Semantics.amount.currencyCode: 'CukyField'
        mrp                        as Mrp,
        @Semantics.amount.currencyCode: 'CukyField'
        bill_totalamount           as Bill_TotalAmount,
        @Semantics.amount.currencyCode: 'CukyField'
        bill_discount              as Bill_Discount,
        @Semantics.amount.currencyCode: 'CukyField'
        bill_gstamount             as Bill_GSTAmount,
        @Semantics.amount.currencyCode: 'CukyField'
        bill_netamount             as Bill_NetAmount,
        @Semantics.amount.currencyCode: 'CukyField'
        bill_totalpaid             as Bill_TotalPaid,
        @Semantics.amount.currencyCode: 'CukyField'
        discountamount             as Discountamount,
        @Semantics.amount.currencyCode: 'CukyField'
        taxamount                  as Taxamount,
        formattedbillno            as FormattedBillNo,
        uhid                       as UHID,
        itemcode                   as ItemCode,
        hsncode                    as HSNCODE,
        @Semantics.amount.currencyCode: 'CukyField'
        gstrate                    as GSTRate,
        @Semantics.amount.currencyCode: 'CukyField'
        cgst                       as CGST,
        @Semantics.amount.currencyCode: 'CukyField'
        sgst                       as SGST,
        @Semantics.amount.currencyCode: 'CukyField'
        igst                       as IGST,
        @Semantics.amount.currencyCode: 'CukyField'
        totalgst                   as TotalGST,
        salesinvoicetype           as SalesInvoiceType,
        b2bbillingcompanyaddressid as B2BBillingCompanyAddressId,
        b2bcompanyid               as B2BCompanyId,
        b2bbranchid                as B2BBranchId,
        b2bdeptid                  as B2BDeptId,
        b2bstorename               as B2BStoreName,
        b2bbranchcode              as B2BBranchCode,
        b2bbranchname              as B2BBranchName,
        b2bbillingcompanyname      as B2BBillingCompanyName,
        inorganicbranchname        as InorganicBranchName,
        inorganiccompanyname       as InorganicCompanyName,
        businessunit               as BusinessUnit,
        netram_sys                 as Netram_Sys,
        plant                      as Plant,
        company_code               as Company_Code,
        to_company                 as ToCompanyCode,
        to_plant                   as ToPlant,
        business_place             as Business_Place,
        section_code               as Section_Code,
        @Semantics.amount.currencyCode: 'CukyField'
        netvalue                   as Netvalue,
        created_by                 as CreatedBy,
        create_date                as CreateDate

}
