@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection View for Stock transfer'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZP_Stock_transfer
  as projection on ZD_stock_transfer
{
  key PK_IssueId,
  key PK_IssueDetailId,
  key Pk_branchid,
      Branch,
      IssueDate,
      TranType,
      FormattedIssueNo,
      SellerBillingCompanyID,
      Seller,
      FromBranchID,
      Frombranch,
      SellerGstno,
      BilltoBillingCompanyID,
      Billto,
      GSTNoBillTo,
      ToBranchID,
      Tobranch,
      ToState,
      PK_ItemId,
      ItemCode,
      SAPItemCode,
      ItemName,
      IOLModel,
      IOLPower,
      Batchid,
      BatchNo,
      ExpDate,
      @Semantics.quantity.unitOfMeasure: 'UnitField'
      IssuedQty,
      @Semantics.amount.currencyCode: 'CukyField'
      Rate,
      @Semantics.amount.currencyCode: 'CukyField'
      Mrp,
      GST,
      @Semantics.amount.currencyCode: 'CukyField'
      BasicAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      DiscountAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      TotalTaxAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      NetValue,
      IssueToDepartmentID,
      IssueToDepartment,
      RequistionDate,
      RequistionNo,
      @Semantics.quantity.unitOfMeasure: 'UnitField'
      RequistionQty,
      InvoiceNo_FinalOutwardno,
      InvoiceDate,
      BillToNameID,
      BNItemNo,
      ItemGroup,
      ItemDescription,
      HSN,
      @Semantics.amount.currencyCode: 'CukyField'
      Amount,
      @Semantics.amount.currencyCode: 'CukyField'
      TaxableAmount,
      TaxPercent,
      @Semantics.amount.currencyCode: 'CukyField'
      IGSTAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      CGSTAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      SGSTAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      NetAmount,
      DocumentName,
      WarehouseStore,
      ApprovalStatus,
      IssueStatus,
      IsAccepted,
      AcceptedDatetime,
      Remarks,
      FromCompanycode,
      FromPlant,
      FromStorageloc,
      ToCompanycode,
      ToPlant,
      ToStorageloc,
      Business_Place,
      Section_Code,
      UnitField,
      CukyField

}
