@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Bill item Projection'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_bill_item_projection
  as projection on ZI_BILL_ITEM

{
      @UI.facet: [{ purpose: #STANDARD , position:  10,label: 'Item',type: #IDENTIFICATION_REFERENCE }]
      @UI.lineItem: [{ position: 10,label: 'BillDetailId' }]
      @UI.identification: [{ position: 10,label: 'BillDetailId'  }]
  key BillDetailId,
      @UI.lineItem: [{ position: 20,label: 'BillId' }]
      @UI.identification: [{ position: 20,label: 'BillId'  }]
  key BillId,
      @UI.lineItem: [{ position: 30,label: 'BillDate' }]
      @UI.identification: [{ position: 30,label: 'BillDate'  }]
      BillDate,
      @UI.lineItem: [{ position: 40,label: 'BillSysId' }]
      @UI.identification: [{ position: 40,label: 'BillSysId'  }]
      BillSysId,
      @UI.lineItem: [{ position: 50,label: 'ServiceCode' }]
      @UI.identification: [{ position: 50,label: 'ServiceCode'  }]
      ServiceCode,
      @UI.lineItem: [{ position: 60,label: 'BranchId' }]
      @UI.identification: [{ position: 60,label: 'BranchId'  }]
      BranchId,
      @UI.lineItem: [{ position: 70,label: 'BranchName' }]
      @UI.identification: [{ position: 70,label: 'BranchName'  }]
      BranchName,
      @UI.lineItem: [{ position: 80,label: 'Region' }]
      @UI.identification: [{ position: 80,label: 'Region'  }]
      Region,
      @UI.lineItem: [{ position: 90,label: 'BillNo' }]
      @UI.identification: [{ position: 90,label: 'BillNo'  }]
      BillNo,
      @UI.lineItem: [{ position: 100,label: 'CrmId' }]
      @UI.identification: [{ position: 100,label: 'CrmId'  }]
      CrmId,
      @UI.lineItem: [{ position: 110,label: 'RegId' }]
      @UI.identification: [{ position: 110,label: 'RegId'  }]
      RegId,
      @UI.lineItem: [{ position: 120,label: 'FirstName' }]
      @UI.identification: [{ position: 120,label: 'FirstName'  }]
      FirstName,
      @UI.lineItem: [{ position: 130,label: 'LastName' }]
      @UI.identification: [{ position: 130,label: 'LastName'  }]
      LastName,
      @UI.lineItem: [{ position: 140,label: 'MobileNo' }]
      @UI.identification: [{ position: 140,label: 'MobileNo'  }]
      MobileNo,
      @UI.lineItem: [{ position: 150,label: 'Sex' }]
      @UI.identification: [{ position: 150,label: 'Sex'  }]
      Sex,
      @UI.lineItem: [{ position: 160,label: 'AgeYear' }]
      @UI.identification: [{ position: 160,label: 'AgeYear'  }]
      AgeYear,
      @UI.lineItem: [{ position: 170,label: 'Dob' }]
      @UI.identification: [{ position: 170,label: 'Dob'  }]
      Dob,
      @UI.lineItem: [{ position: 180,label: 'DoctorName' }]
      @UI.identification: [{ position: 180,label: 'DoctorName'  }]
      DoctorName,
      @UI.lineItem: [{ position: 190,label: 'RefType' }]
      @UI.identification: [{ position: 190,label: 'RefType'  }]
      RefType,
      @UI.lineItem: [{ position: 200,label: 'ReferredByName' }]
      @UI.identification: [{ position: 200,label: 'ReferredByName'  }]
      ReferredByName,
      @UI.lineItem: [{ position: 210,label: 'PartyName' }]
      @UI.identification: [{ position: 210,label: 'PartyName'  }]
      PartyName,
      @UI.lineItem: [{ position: 220,label: 'PartySubcategory' }]
      @UI.identification: [{ position: 220,label: 'PartySubcategory'  }]
      PartySubcategory,
      @UI.lineItem: [{ position: 230,label: 'PartyType' }]
      @UI.identification: [{ position: 230,label: 'PartyType'  }]
      PartyType,
      @UI.lineItem: [{ position: 240,label: 'BillingHead' }]
      @UI.identification: [{ position: 240,label: 'BillingHead'  }]
      BillingHead,
      @UI.lineItem: [{ position:250,label: 'DiscountReason' }]
      @UI.identification: [{ position: 250,label: 'DiscountReason'  }]
      DiscountReason,
      @UI.lineItem: [{ position: 260,label: 'DeptName' }]
      @UI.identification: [{ position: 260,label: 'DeptName'  }]
      DeptName,
      @UI.lineItem: [{ position: 270,label: 'CategoryName' }]
      @UI.identification: [{ position: 270,label: 'CategoryName'  }]
      CategoryName,
      @UI.lineItem: [{ position: 280,label: 'UnitField' }]
      @UI.identification: [{ position: 280,label: 'UnitField'  }]
      UnitField,
      @UI.lineItem: [{ position: 290,label: 'Qty' }]
      @UI.identification: [{ position: 290,label: 'Qty'  }]
      @Semantics.quantity.unitOfMeasure: 'UnitField'
      Qty,
      @Semantics.amount.currencyCode: 'Netwr'
      @UI.lineItem: [{ position: 300,label: 'Rate' }]
      @UI.identification: [{ position: 300,label: 'Rate'  }]
      Rate,
      @Semantics.amount.currencyCode: 'Netwr'
      @UI.lineItem: [{ position: 310,label: 'Discount' }]
      @UI.identification: [{ position: 310,label: 'Discount'  }]
      Discount,
      @UI.lineItem: [{ position: 320,label: 'NetAmt' }]
      @UI.identification: [{ position: 320,label: 'NetAmt'  }]
      NetAmt,
      @UI.lineItem: [{ position: 330,label: 'Bill_TotalAmount' }]
      @UI.identification: [{ position: 330,label: 'Bill_TotalAmount'  }]
      Bill_TotalAmount,
      @UI.lineItem: [{ position: 340,label: 'Bill_DiscountAmount' }]
      @UI.identification: [{ position: 340,label: 'Bill_DiscountAmount'  }]
      Bill_DiscountAmount,
      @UI.lineItem: [{ position: 350,label: 'Bill_NetAmount' }]
      @UI.identification: [{ position: 350,label: 'Bill_NetAmount'  }]
      Bill_NetAmount,
      @UI.lineItem: [{ position: 360,label: 'Bill_InsuranceAmount' }]
      @UI.identification: [{ position: 360,label: 'Bill_InsuranceAmount'  }]
      Bill_InsuranceAmount,
      @UI.lineItem: [{ position: 370,label: 'Bill_PatientAmount' }]
      @UI.identification: [{ position: 370,label: 'Bill_PatientAmount'  }]
      Bill_PatientAmount,
      @UI.lineItem: [{ position: 380,label: 'ServiceId' }]
      @UI.identification: [{ position: 380,label: 'ServiceId'  }]
      ServiceId,
      @UI.lineItem: [{ position: 390,label: 'ServiceName' }]
      @UI.identification: [{ position: 390,label: 'ServiceName'  }]
      ServiceName,
      @UI.lineItem: [{ position: 400,label: 'Messgae' }]
      @UI.identification: [{ position: 400,label: 'Messgae'  }]
      Messgae,
      @UI.lineItem: [{ position: 410,label: 'Netram_Sys' }]
      @UI.identification: [{ position: 410,label: 'Netram_Sys'  }]
      Netram_Sys,
      @UI.lineItem: [{ position: 420,label: 'Plant' }]
      @UI.identification: [{ position: 420,label: 'Plant'  }]
      Plant,
      @UI.lineItem: [{ position: 430,label: 'Company_Code' }]
      @UI.identification: [{ position: 430,label: 'Company_Code'  }]
      Company_Code,
      @UI.lineItem: [{ position: 440,label: 'Business_Place' }]
      @UI.identification: [{ position: 440,label: 'Business_Place'  }]
      Business_Place,
      @UI.lineItem: [{ position: 450,label: 'Section_Code' }]
      @UI.identification: [{ position: 450,label: 'Section_Code'  }]
      Section_Code,
      @UI.lineItem: [{ position: 460,label: 'FormattedBillNo' }]
      @UI.identification: [{ position: 460,label: 'FormattedBillNo'  }]
      FormattedBillNo,
      @UI.lineItem: [{ position: 470,label: 'UHID' }]
      @UI.identification: [{ position: 470,label: 'UHID'  }]
      UHID,
      @UI.lineItem: [{ position: 480,label: 'BusinessUnit' }]
      @UI.identification: [{ position: 480,label: 'BusinessUnit'  }]
      BusinessUnit,
      @UI.lineItem: [{ position: 490,label: 'DiscountType' }]
      @UI.identification: [{ position: 490,label: 'DiscountType'  }]
      DiscountType,
      @UI.lineItem: [{ position: 500,label: 'CreatedBy' }]
      @UI.identification: [{ position: 500,label: 'CreatedBy'  }]
      CreatedBy,
      @UI.lineItem: [{ position: 510,label: 'CreateDate' }]
      @UI.identification: [{ position: 510,label: 'CreateDate'  }]
      CreateDate,
      @UI.lineItem: [{ position: 520,label: 'Netwr' }]
      @UI.identification: [{ position: 520,label: 'Netwr'  }]
      @Semantics.currencyCode: true
      Netwr,
      /* Associations */
      _header : redirected to parent ZI_bill_header_projection
      //    _association_name // Make association public
}
