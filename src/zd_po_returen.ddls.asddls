@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Data defination for PO return'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZD_PO_RETUREN
  as select from zpo_returen
{
  key pk_purchasereturndetailid as PkPurchasereturndetailid,
  key pk_purchasereturnid       as PK_PurchaseReturnId,
  key supplierid                as PK_SupplierId,
      sap_po_no                 as SapPoNo,
      sap_po_item               as SapPoItem,
      suppliername              as SupplierName,
      company_id                as FK_BillingCompanyId,
      branch_id                 as FK_BranchId,
      branch_name               as BranchName,
      sap_supplier_id           as SapSupplierId,
      returndate                as PurchaseReturnDate,
      returnedby                as ReturnedBy,
      item_id                   as PK_ItemId,
      itemgroup                 as ItemGroup,
      itemcode                  as ItemCode,
      itemname                  as ItemName,
      itemtype                  as ItemType,
      sapitem_code              as SAPItemCode,
      batchno                   as BatchNo,
      expdate                   as ExpDate,
      iolmodel                  as IOLModel,
      iolpower                  as IOLPower,
      @Semantics.quantity.unitOfMeasure: 'UnitField'
      returnqty                 as ReturnQty,
      gstper                    as GstPer,
      @Semantics.amount.currencyCode: 'Netwr'
      gstamount                 as GstAmount,
      @Semantics.amount.currencyCode: 'Netwr'
      basic_amount              as BasicAmount,
      @Semantics.amount.currencyCode: 'Netwr'
      discount                  as DiscountAmount,
      @Semantics.amount.currencyCode: 'Netwr'
      net_value                 as NetValue,
      batch_id                  as BatchId,
      companycode               as CompanyCode,
      plant                     as Plant,
      unitfield                 as UnitField,
      netwr                     as Netwr
}
