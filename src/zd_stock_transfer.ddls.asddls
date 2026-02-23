@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Data definition of Stock Transfer'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZD_stock_transfer
  as select from zfi_stock_trsfr

{
  key pk_issueid               as PK_IssueId,
  key pk_issuedetailid         as PK_IssueDetailId,
  key pk_branchid              as Pk_branchid,
      branch                   as Branch,
      issue_date               as IssueDate,
      trantype                 as TranType,
      formattedissueno         as FormattedIssueNo,
      sellerbillingcompanyid   as SellerBillingCompanyID,
      seller                   as Seller,
      frombranchid             as FromBranchID,
      frombranch               as Frombranch,
      sellergstno              as SellerGstno,
      billtobillingcompanyid   as BilltoBillingCompanyID,
      billto                   as Billto,
      gstnobillto              as GSTNoBillTo,
      tobranchid               as ToBranchID,
      tobranch                 as Tobranch,
      tostate                  as ToState,
      pk_itemid                as PK_ItemId,
      itemcode                 as ItemCode,
      sapitemcode              as SAPItemCode,
      itemname                 as ItemName,
      iolmodel                 as IOLModel,
      iolpower                 as IOLPower,
      batchid                  as Batchid,
      batchno                  as BatchNo,
      expdate                  as ExpDate,
      @Semantics.quantity.unitOfMeasure: 'UnitField'
      issuedqty                as IssuedQty,
      @Semantics.amount.currencyCode: 'CukyField'
      rate                     as Rate,
      @Semantics.amount.currencyCode: 'CukyField'
      mrp                      as Mrp,
      gst                      as GST,
      @Semantics.amount.currencyCode: 'CukyField'
      basicamount              as BasicAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      discountamount           as DiscountAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      totaltaxamount           as TotalTaxAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      netvalue                 as NetValue,
      issuetodepartmentid      as IssueToDepartmentID,
      issuetodepartment        as IssueToDepartment,
      requistiondate           as RequistionDate,
      requistionno             as RequistionNo,
      @Semantics.quantity.unitOfMeasure: 'UnitField'
      requistionqty            as RequistionQty,
      invoiceno_finaloutwardno as InvoiceNo_FinalOutwardno,
      invoice_date             as InvoiceDate,
      billto_nameid            as BillToNameID,
      bill_itemno              as BNItemNo,
      itemgroup                as ItemGroup,
      item_des                 as ItemDescription,
      hsn                      as HSN,
      @Semantics.amount.currencyCode: 'CukyField'
      amount                   as Amount,
      @Semantics.amount.currencyCode: 'CukyField'
      taxableamount            as TaxableAmount,
      taxpercent               as TaxPercent,
      @Semantics.amount.currencyCode: 'CukyField'
      igstamount               as IGSTAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      cgstamount               as CGSTAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      sgstamount               as SGSTAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      netamount                as NetAmount,
      documentname              as DocumentName,
      warehousestore           as WarehouseStore,
      approvalstatus           as ApprovalStatus,
      issuestatus              as IssueStatus,
      isaccepted               as IsAccepted,
      accepteddatetime         as AcceptedDatetime,
      remarks                  as Remarks,
      fromcompanycode          as FromCompanycode,
      fromplant                as FromPlant,
      fromstorageloc           as FromStorageloc,
      tocompanycode            as ToCompanycode,
      toplant                  as ToPlant,
      tostorageloc             as ToStorageloc,
      business_place           as Business_Place,
      section_code             as Section_Code,
      unit_field               as UnitField,
      cuky_field               as CukyField

}
