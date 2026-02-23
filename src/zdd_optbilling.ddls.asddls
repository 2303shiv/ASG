@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Optical Billing Netram'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZDD_OPTBILLING
  as select from zfi_opt_billing
{
  key fk_billid          as FkBillid,
  key fk_branchid        as FkBranchid,
  key salesorderdetailid as PK_SalesOrderDetailId,
  key item_typ           as Itemtype,
  key item_code          as ItemCode,
  key item_id            as ItemId,
  key eye                as EYE,
  key bill_sys_id        as BillSysId,
      item_name          as ItemName,
      gender             as Gender,
      branchname         as Branchname,
      region             as Region,
      billdate           as Billdate,
      billno             as Billno,
      crmid              as Crmid,
      pk_regid           as PkRegid,
      patientname        as Patientname,
      mobileno           as Mobileno,
      orderstatus        as Orderstatus,
      deliverydate       as Deliverydate,
      deliverymode       as Deliverymode,
      hsn_code           as HSNCode,
      service_code       as ServiceCode,
      service_name       as ServiceName,
      bill_time          as BillTime,
      cancelled          as Cancelled,
      patient_id         as PatientID,
      patientgst_in      as PatientGSTINNo,
      billing_company_id as FK_BillingCompanyId,
      service_type       as ServiceType,
      batchid            as BatchId,
      sapitem_code       as SAPItemCode,
      cancelleddate      as Cancelleddate,
      dcdate             as Dcdate,
      dcno               as Dcno,
      discountreason     as Discountreason,
      fk_doctorid        as FkDoctorid,
      doctorname         as Doctorname,
      remarks            as Remarks,
      referredby         as Referredby,
      isclose            as Isclose,
      orderno            as Orderno,
      orderdate          as Orderdate,
      //      case
      //         when orderdate <> '00000000' then  orderdate end as Orderdate,
      isserviceorder     as Isserviceorder,
      isreplacement      as Isreplacement,
      ownframe           as Ownframe,
      ownlens            as Ownlens,
      promisdate         as Promisdate,
      itemgroup          as Itemgroup,
      itemdescription    as Itemdescription,
      barcode            as Barcode,
      // Quantity with Unit
      @Semantics.quantity.unitOfMeasure: 'UnitField'
      qty                as Qty,
      unit_field         as UnitField,
      // Amount with Currency
      @Semantics.amount.currencyCode: 'CukyField'
      mrp                as Mrp,
      @Semantics.amount.currencyCode: 'CukyField'
      bill_orderamount   as Bill_OrderAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      bill_discount      as Bill_Discount,
      @Semantics.amount.currencyCode: 'CukyField'
      bill_gstamount     as Bill_GSTAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      bill_netamount     as Bill_NetAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      gross_amount       as GrossAmount,
      @Semantics.amount.currencyCode: 'CukyField'
      taxable_amount     as TaxableAmount,

      gst_rate           as GSTRate,
      @Semantics.amount.currencyCode: 'CukyField'
      cgst               as CGST,
      @Semantics.amount.currencyCode: 'CukyField'
      sgst               as SGST,
      @Semantics.amount.currencyCode: 'CukyField'
      igst               as IGST,
      @Semantics.amount.currencyCode: 'CukyField'
      total_gst          as TotalGST,
      @Semantics.amount.currencyCode: 'CukyField'
      total_sale_inc_gst as TotalSalesIncludingGST,

      @Semantics.amount.currencyCode: 'CukyField'
      discount           as Discount,
      cuky_field         as CukyField,
      state_name         as StateName,
      state_name2        as StateName2,
      bill_created_by    as BillCreatedBy,
      login_branchid     as LoginBranchID,
      netram_sys         as Netram_Sys,
      plant              as Plant,
      company_code       as Company_Code,
      business_place     as Business_Place,
      section_code       as Section_Code,
      businessunit       as BusinessUnit,
      created_by         as CreatedBy,
      create_date        as CreateDate






}
