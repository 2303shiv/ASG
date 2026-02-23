CLASS zcl_deletedata_billing DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES  if_oo_adt_classrun .
  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_DELETEDATA_BILLING IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.

    TYPES: r_bdate    TYPE RANGE OF zfibill_netram-bill_date,
           r_billid   TYPE RANGE OF zfibill_netram-bill_id,
           r_branchid TYPE RANGE OF zfibill_netram-branch_id.

    DATA : lr_bdate    TYPE r_bdate,
           lr_billid   TYPE r_billid,
           lr_branchid TYPE r_branchid.


    SELECT * FROM zfibill_netram   WHERE bill_date IN @lr_bdate AND bill_id IN @lr_billid AND branch_id IN @lr_branchid INTO TABLE @DATA(lt_netram6)   .
    DELETE zfibill_netram FROM   TABLE @lt_netram6.

    SELECT * FROM zfi_prmy_collect  WHERE receiptdate IN @lr_bdate AND receipt_id IN @lr_billid  AND branch_id IN @lr_branchid INTO TABLE @DATA(lt_netram1)  .
    DELETE zfi_prmy_collect FROM   TABLE @lt_netram1.

    SELECT * FROM zfi_opt_billing WHERE fk_billid IN @lr_billid AND billdate IN @lr_bdate AND fk_branchid IN @lr_branchid  INTO TABLE @DATA(lt_netram).
    DELETE zfi_opt_billing FROM TABLE @lt_netram.

    SELECT * FROM zfi_opt_collect  WHERE  advanced_id IN @lr_billid  AND paymentdate IN @lr_bdate AND branch_id IN @lr_branchid INTO TABLE @DATA(lt_netram2).
    DELETE zfi_opt_collect  FROM TABLE @lt_netram2.

    SELECT * FROM zfi_phrmacy_bill  WHERE fk_billid IN @lr_billid AND billdate IN @lr_bdate AND fk_branchid IN @lr_branchid INTO TABLE @DATA(lt_netram3) .
    DELETE zfi_phrmacy_bill FROM TABLE @lt_netram3.


    SELECT * FROM zfi_hstp_collect  WHERE  receipt_id IN @lr_billid  AND paymentdate IN @lr_bdate AND branch_id IN @lr_branchid INTO TABLE @DATA(lt_netram4) .
    DELETE zfi_hstp_collect FROM TABLE @lt_netram4.

    SELECT * FROM zdepartmet_stock  WHERE transferdate IN @lr_bdate AND pk_tranid IN @lr_billid AND fk_branchid IN @lr_branchid INTO TABLE @DATA(lt_netram5) .
    DELETE zdepartmet_stock  FROM TABLE @lt_netram5.
*
*    SELECT * FROM zdepartmet_stock WHERE pk_tranid = '18837' INTO TABLE @DATA(lt_netram3).
*    DELETE zdepartmet_stock FROM TABLE @lt_netram3.

    SELECT * FROM zpo_returen  WHERE pk_purchasereturnid  IN @lr_billid AND returndate IN @lr_bdate AND branch_id IN @lr_branchid INTO TABLE @DATA(lt_netram7).
    DELETE zpo_returen FROM TABLE @lt_netram7.

    SELECT * FROM zfi_stock_trsfr WHERE issue_date  IN @lr_bdate  AND pk_issueid IN @lr_billid  INTO TABLE @DATA(lt_netram8).
    DELETE zfi_stock_trsfr FROM TABLE @lt_netram8.

    SELECT * FROM zfi_tpa_cus_map INTO TABLE @DATA(lt_cust).
    DELETE zfi_tpa_cus_map FROM TABLE @lt_cust.

*    SELECT * FROM zfi_opt_collect whERE paymentdate = '20251107' INTO TABLE @DATA(lt_netram4) .
*    DELETE zfi_opt_collect FROM   TABLE @lt_netram4.

*    SELECT * FROM zfi_prmy_collect whERE receiptdate = '20250730' INTO TABLE @DATA(lt_netram5) .
*    DELETE zfi_prmy_collect FROM   TABLE @lt_netram5.


  ENDMETHOD.
ENDCLASS.
