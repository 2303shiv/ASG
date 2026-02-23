@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection View for PO Return'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZP_PO_RETURN
  as projection on ZD_PO_RETUREN
{
  key PkPurchasereturndetailid,
  key PK_PurchaseReturnId,
  key PK_SupplierId,
      SapPoNo,
      SapPoItem,
      SupplierName,
      FK_BillingCompanyId,
      FK_BranchId,
      BranchName,
      SapSupplierId,
      PurchaseReturnDate,
      ReturnedBy,
      PK_ItemId,
      ItemGroup,
      ItemCode,
      ItemName,
      ItemType,
      SAPItemCode,
      BatchNo,
      ExpDate,
      IOLModel,
      IOLPower,
      @Semantics.quantity.unitOfMeasure: 'UnitField'
      ReturnQty,
      GstPer,
      @Semantics.amount.currencyCode: 'Netwr'
      GstAmount,
      @Semantics.amount.currencyCode: 'Netwr'
      BasicAmount,
      @Semantics.amount.currencyCode: 'Netwr'
      DiscountAmount,
      @Semantics.amount.currencyCode: 'Netwr'
      NetValue,
      BatchId,
      CompanyCode,
      Plant,
      UnitField,
      Netwr
}
