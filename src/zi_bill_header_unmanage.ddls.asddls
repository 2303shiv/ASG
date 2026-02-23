@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Deep structure for hospital Billing'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZI_BILL_HEADER_UNMANAGE as select from zfibill_netram as _header
 composition  [0..*] of  ZI_BILL_ITEM_UNMANAE as _item 

{
  key bill_date as BillDate,
 _item
}

//association [0..*] to ZI_BILL_ITEM as _Items
//  on $projection.BillID = _Items.BillID
