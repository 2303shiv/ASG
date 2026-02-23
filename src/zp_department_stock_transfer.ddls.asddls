@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection View for Department Stock transfer'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZP_department_Stock_transfer
  as projection on ZD_Department_stock_transfer

{
  key PK_TranID,
  key PK_TransferDetailID,
  key FK_BranchID,
      Transferno,
      FormattedTransferNo,
      TransferType,
      TransferDate,
      FromBillingCompanyID,
      FromCompany,
      FromBranchID,
      FromBranch,
      FromStoreDeptID,
      FromStoreDeptName,
      ToBillingCompanyID,
      ToCompany,
      TobranchID,
      Tobranch,
      ToStoreDeptID,
      ToStoreDeptName,
      PK_ItemId,
      ItemCode,
      SAPItemCode,
      Itemname,
      Batchid,
      BatchNo,
      ExpDate,
      IOLModel,
      IOLPower,
      @Semantics.quantity.unitOfMeasure: 'UnitField'
      Issuedqty,
      @Semantics.amount.currencyCode: 'CukyField'
      Price,
      @Semantics.amount.currencyCode: 'CukyField'
      Mrp,
      @Semantics.amount.currencyCode: 'CukyField'
      Total,
      GSTPer,
      @Semantics.amount.currencyCode: 'CukyField'
      Gstamount,
      @Semantics.amount.currencyCode: 'CukyField'
      Netamount,
      IsApproved,
      Accepted,
      IsRejected,
      Fromcompanycode,
      Fromplant,
      Fromstorageloc,
      Tocompanycode,
      Toplant,
      Tostorageloc,
      Business_Place,
      Section_Code,
      UnitField,
      CukyField
}
