@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Bill header Projection'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZI_bill_header_projection
  as projection on ZI_BILL_HEADER

{
      @UI.facet: [{ purpose: #STANDARD,
                   position: 10,
                    label: 'Header' ,
                   type: #IDENTIFICATION_REFERENCE },
                   { purpose: #STANDARD ,  position:  20, label: 'Item' , type: #LINEITEM_REFERENCE , targetElement: '_item'  }]
      @UI.lineItem: [{ position: 10 , label: 'Bill_Date' }]
      @UI.identification: [{ position: 10, label: 'Bill_Date'  }]
  key BillDate,
      /* Associations */
      _item : redirected to composition child ZI_bill_item_projection
      //    _association_name // Make association public
}
