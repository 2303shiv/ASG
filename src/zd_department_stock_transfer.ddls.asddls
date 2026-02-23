@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Data definition of Depatment Stock Transfer'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZD_Department_stock_transfer
  as select from zdepartmet_stock

{
  key pk_tranid            as PK_TranID,
  key pk_transferdetailid  as PK_TransferDetailID,
  key fk_branchid          as FK_BranchID,
      transferno           as Transferno,
      formattedtransferno  as FormattedTransferNo,
      transfertype         as TransferType,
      transferdate         as TransferDate,
      frombillingcompanyid as FromBillingCompanyID,
      fromcompany          as FromCompany,
      frombranchid         as FromBranchID,
      frombranch           as FromBranch,
      fromstoredeptid      as FromStoreDeptID,
      fromstoredeptname    as FromStoreDeptName,
      tobillingcompanyid   as ToBillingCompanyID,
      tocompany            as ToCompany,
      tobranchid           as TobranchID,
      tobranch             as Tobranch,
      tostoredeptid        as ToStoreDeptID,
      tostoredeptname      as ToStoreDeptName,
      pk_itemid            as PK_ItemId,
      itemcode             as ItemCode,
      sapitemcode          as SAPItemCode,
      itemname             as Itemname,
      batchid              as Batchid,
      batchno              as BatchNo,
      expdate              as ExpDate,
      iolmodel             as IOLModel,
      iolpower             as IOLPower,
      @Semantics.quantity.unitOfMeasure: 'UnitField'
      issuedqty            as Issuedqty,
      @Semantics.amount.currencyCode: 'CukyField'
      price                as Price,
      @Semantics.amount.currencyCode: 'CukyField'
      mrp                  as Mrp,
      @Semantics.amount.currencyCode: 'CukyField'
      total                as Total,
      gstper               as GSTPer,
      @Semantics.amount.currencyCode: 'CukyField'
      gstamount            as Gstamount,
      @Semantics.amount.currencyCode: 'CukyField'
      netamount            as Netamount,
      isapproved           as IsApproved,
      accepted             as Accepted,
      isrejected           as IsRejected,
      fromcompanycode      as Fromcompanycode,
      fromplant            as Fromplant,
      fromstorageloc       as Fromstorageloc,
      tocompanycode        as Tocompanycode,
      toplant              as Toplant,
      tostorageloc         as Tostorageloc,
      business_place       as Business_Place,
      section_code         as Section_Code,
      unit_field           as UnitField,
      cuky_field           as CukyField

}
