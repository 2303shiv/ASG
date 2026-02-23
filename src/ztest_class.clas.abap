CLASS ztest_class DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS post_customer_to_gl.
ENDCLASS.



CLASS ZTEST_CLASS IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
    TRY.
        post_customer_to_gl(  ).
*        out->write( |Customer → GL posting finished successfully| ).
      CATCH cx_root INTO DATA(lx).
        out->write( |Error: { lx->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD post_customer_to_gl.


*    DATA: lt_entry              TYPE TABLE FOR ACTION IMPORT i_journalentrytp~post,
*          ls_entry              LIKE LINE OF lt_entry,
*          ls_glitem             LIKE LINE OF ls_entry-%param-_glitems,
*          ls_aritem             LIKE LINE OF ls_entry-%param-_aritems,
*          ls_tax                LIKE LINE OF ls_entry-%param-_taxitems,
*          ls_tax_withholding    LIKE LINE OF ls_entry-%param-_withholdingtaxitems,
*          ls_amount             LIKE LINE OF ls_glitem-_currencyamount,
*          ls_tax_amt            LIKE LINE OF ls_tax-_currencyamount,
*          ls_tax_witholding_amt LIKE LINE OF ls_tax_withholding-_currencyamount,
*          out                   TYPE REF TO  if_oo_adt_classrun_out,
    DATA  lv_cid                TYPE abp_behv_cid..
*
*    "--------------------------------------------------------
*    " 1. Read from your Z table (unposted customer bills)
*    "--------------------------------------------------------
*
    TRY.
        lv_cid = to_upper( cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ) ).
      CATCH cx_uuid_error.
        ASSERT 1 = 0.
    ENDTRY.
*
*    SELECT * FROM zfibill_netram
*             WHERE posted = @abap_false AND bill_id = '695226'
*             INTO TABLE @DATA(lt_bills) .
*
**    LOOP AT lt_bills INTO DATA(ls_bill).
**
**      CLEAR ls_entry.
**      ls_entry-%cid =   lv_cid. "ls_bill-bill_id.      " use bill id as CID
**      ls_entry-%param-companycode             = '2000'.
**      ls_entry-%param-businesstransactiontype = 'RFBU'.
**      ls_entry-%param-accountingdocumenttype  = 'DR'.
**      ls_entry-%param-postingfiscalperiod = '06'.
***      ls_entry-%param-DocumentReferenceID = 'BKPF'.
**      ls_entry-%param-documentdate            = ls_bill-bill_date.
**      ls_entry-%param-postingdate             = ls_bill-bill_date.
**      ls_entry-%param-accountingdocumentheadertext = ls_bill-party_name.
**      ls_entry-%param-createdbyuser           = sy-uname.
**
**
**      "-------------------------------
**      " Customer Line (Debit)
**      "-------------------------------
***      CLEAR ls_glitem.
***      ls_glitem-glaccountlineitem = '001'.
***      ls_glitem-glaccount = '12000012'.
***      ls_glitem-documentitemtext  = ls_bill-doctor_name.
**      CLEAR ls_aritem.
**      ls_aritem-glaccountlineitem = '000001'.
**      ls_aritem-customer          = '0012000012'.
**      ls_aritem-businessplace = 'PB01'.
**      ls_aritem-documentitemtext  = ls_bill-doctor_name.
**
**
**
**      CLEAR ls_amount.
**      ls_amount-currencyrole = '00'.
**      ls_amount-currency     = 'INR'.
**      ls_amount-journalentryitemamount = ls_bill-netamt. " Debit
**      APPEND ls_amount TO ls_glitem-_currencyamount.
**      APPEND ls_aritem TO ls_entry-%param-_aritems.
**
**      "-------------------------------
**      " GL Line (Credit)
**      "-------------------------------
**      CLEAR ls_glitem.
**      ls_glitem-glaccountlineitem = '000050'.
**      ls_glitem-companycode = '2000'.
**      ls_glitem-glaccount         = '0050000120'.
**      ls_glitem-documentitemtext  = 'Offset GL'.
**      ls_glitem-profitcenter = '2001-COM'.
***      ls_glitem-BusinessPlace = 'PB01'.
**      ls_glitem-taxcode = 'F0'.
**      ls_glitem-taxcountry = 'IN'.
**
**
**      CLEAR ls_amount.
**      ls_amount-currencyrole = '00'.
**      ls_amount-currency     = 'INR'.
**      ls_amount-journalentryitemamount = ls_bill-netamt. " Credit
**      APPEND ls_amount TO ls_glitem-_currencyamount.
**      APPEND ls_glitem TO ls_entry-%param-_glitems.
**
**      " Add to request table
**      APPEND ls_entry TO lt_entry.
**    ENDLOOP.
*
*    LOOP AT lt_bills INTO DATA(ls_bill).
*
*      CLEAR ls_entry.
*      " ... your header data assignment remains the same ...
*      ls_entry-%cid = lv_cid.
*      ls_entry-%param-companycode             = '2000'.
*      ls_entry-%param-businesstransactiontype = 'RFBU'.
*      ls_entry-%param-accountingdocumenttype  = 'DR'.
*      ls_entry-%param-postingfiscalperiod     = '06'.
*      ls_entry-%param-taxdeterminationdate = ls_bill-bill_date.
*      ls_entry-%param-documentdate            = ls_bill-bill_date.
*      ls_entry-%param-postingdate             = ls_bill-bill_date.
*      ls_entry-%param-accountingdocumentheadertext = ls_bill-party_name.
*      ls_entry-%param-createdbyuser           = sy-uname.
*
*
*      "-------------------------------
*      " Customer Line (Debit) - Item 1
*      "-------------------------------
*      CLEAR ls_aritem.
*      ls_aritem-glaccountlineitem = '000001'. " Unique item number
*      ls_aritem-taxcode = 'F0'.
*      ls_aritem-taxcountry = 'IN'.
*      ls_aritem-customer          = '0012000012'. " Your customer number
*      ls_aritem-businessplace     = 'PB01'. " Often required for customer lines
*      ls_aritem-documentitemtext  = ls_bill-doctor_name.
*      ls_aritem-businesssectioncode = '1836'.
*
*
*
*      " Correctly assign the amount to the CUSTOMER line item itself
*      CLEAR ls_amount.
*      ls_amount-currencyrole = '00'. " Transaction Currency
*      ls_amount-currency     = 'INR'.
*      ls_amount-journalentryitemamount = '1000.00'." Debit Amount
*      ls_amount-taxbaseamount = '1000'.
*
*      APPEND ls_amount TO ls_aritem-_currencyamount.
*      " Append the completed customer line item to the header
*      APPEND ls_aritem TO ls_entry-%param-_aritems.
*
*      "-------------------------------
*      " GL Line (Credit) - Item 2
*      "-------------------------------
*      CLEAR ls_glitem.
*      ls_glitem-glaccountlineitem = '000002'. " <-- MUST BE DIFFERENT from the customer item number
*      ls_glitem-companycode       = '2000'. " Company code is mandatory for GL lines
*      ls_glitem-glaccount         = '0050000120'. " Your revenue or clearing GL account
*      ls_glitem-documentitemtext  = 'Revenue from TPA'.
*      ls_glitem-profitcenter      = '2001-COM'.
*      ls_glitem-taxcode           = 'F0'.
*      ls_glitem-taxcountry        = 'IN'.
*
*      " Assign the amount to the GL line item
*      CLEAR ls_amount.
*      ls_amount-currencyrole = '00'.
*      ls_amount-currency     = 'INR'.
*      ls_amount-journalentryitemamount = '1000.00' ."* -1. " <-- CRITICAL: Credit amount must be NEGATIVE
*      ls_amount-taxbaseamount = '1000'.
*      APPEND ls_amount TO ls_glitem-_currencyamount.
*      APPEND ls_glitem TO ls_entry-%param-_glitems.
*
*
**
****-------------TAX -------------
***
**  -------- Line Item 1 ---------------------
*
*      CLEAR ls_tax.
*      ls_tax-glaccountlineitem         = '000001'. " e.g. '000001'
*      ls_tax-taxcode                   = 'F0'.
*      ls_tax-taxcountry                = 'IN'.
*      ls_tax-taxdeterminationdate      = ls_bill-bill_date.
**      ls_tax-taxitemacctgdocitemref    = '000001'." ls_aritem-glaccountlineitem. " reference back to AR line
*
*
*      ls_tax_amt-currencyrole             = '00'.     " Transaction currency
*      ls_tax_amt-currency                 = 'INR'.
*      ls_tax_amt-journalentryitemamount   = '1000.00'."ls_bill-netamt. " Base amount
*      ls_tax_amt-taxbaseamount  = '1000'."ls_bill-netamt.
*      ls_tax_amt-taxamount = '0.00'.
*      APPEND ls_tax_amt TO ls_tax-_currencyamount.
*      APPEND ls_tax TO ls_entry-%param-_taxitems.
**
**      """"""" Limne Item 2 """""""""""""""
***
*      CLEAR ls_tax.
*      ls_tax-glaccountlineitem         = '000002'.   " reference GL item
*      ls_tax-taxcode                   = 'F0'.
*      ls_tax-taxcountry                = 'IN'.
*      ls_tax-taxdeterminationdate      = ls_bill-bill_date.
**      ls_tax-taxitemacctgdocitemref    = '000002'.   " tie back to GL line
**
*      CLEAR ls_tax_amt.
*      ls_tax_amt-currencyrole           = '00'.
*      ls_tax_amt-currency               = 'INR'.
*      ls_tax_amt-journalentryitemamount = '1000.00'.
*      ls_tax_amt-taxbaseamount          = '1000'." ls_bill-netamt. " base required
*      ls_tax_amt-taxamount              = '0.00'.
**
*      APPEND ls_tax_amt TO ls_tax-_currencyamount.
*      APPEND ls_tax TO ls_entry-%param-_taxitems.
*
*
*
*
*      APPEND ls_entry TO lt_entry.
*      " Append the completed GL line item to the header
**      APPEND ls_glitem TO ls_entry-%param-_glitems.
*
*
*    ENDLOOP.
*
*    "--------------------------------------------------------
*    " 2. Call the Journal Entry Post API
*    "--------------------------------------------------------
*    IF lt_entry IS NOT INITIAL.
*      MODIFY ENTITIES OF i_journalentrytp
*      ENTITY journalentry
*      EXECUTE post FROM lt_entry
*        FAILED   DATA(ls_post_failed)
*        REPORTED DATA(ls_post_reported)
*        MAPPED   DATA(ls_post_mapped).
*
*      IF ls_post_failed IS NOT INITIAL.
*        " Handle errors
*        LOOP AT ls_post_reported-journalentry INTO DATA(ls_report).
**        out->write( |CID: { ls_report-%cid } - Error: { ls_report-%msg }| )
*          DATA(lv_result) = ls_report-%msg->if_message~get_text( ).
*        ENDLOOP.
*
*      ELSE.
*        COMMIT ENTITIES BEGIN
*        RESPONSE OF i_journalentrytp
*        FAILED DATA(lt_commit_failed)
*        REPORTED DATA(lt_commit_reported).
*        ...
*        COMMIT ENTITIES END.
*
*      ENDIF.
*      " Mark bills as posted
*      LOOP AT ls_post_mapped-journalentry INTO DATA(ls_je_mapped).
*        UPDATE zfibill_netram
*           SET posted = @abap_true
*         WHERE bill_id = @ls_je_mapped-%cid.
*      ENDLOOP.
*
*    ENDIF.
    DATA: lt_entry  TYPE TABLE FOR ACTION IMPORT i_journalentrytp~post,
          ls_entry  LIKE LINE OF lt_entry,
          ls_item   LIKE LINE OF ls_entry-%param-_glitems,
          ls_aritem LIKE LINE OF ls_entry-%param-_aritems,
          ls_amt    LIKE LINE OF ls_item-_currencyamount,
          ls_tax    LIKE LINE OF ls_entry-%param-_taxitems,
          ls_taxamt LIKE LINE OF ls_tax-_currencyamount.



    SELECT * FROM zfibill_netram
                 WHERE posted = @abap_false AND bill_id = '695226'
                 INTO TABLE @DATA(lt_bills) .
*
    LOOP AT lt_bills INTO DATA(ls_bill).

      CLEAR ls_entry.
      ls_entry-%cid =   lv_cid. "ls_bill-bill_id.      " use bill id as CID
      ls_entry-%param-companycode             = '2000'.
      ls_entry-%param-businesstransactiontype = 'RFBU'.
      ls_entry-%param-accountingdocumenttype  = 'DR'.
      ls_entry-%param-postingfiscalperiod = '06'.
      ls_entry-%param-taxdeterminationdate = ls_bill-bill_date.
*      ls_entry-%param-DocumentReferenceID = 'BKPF'.
      ls_entry-%param-documentdate            = ls_bill-bill_date.
      ls_entry-%param-postingdate             = ls_bill-bill_date.
      ls_entry-%param-accountingdocumentheadertext = ls_bill-party_name.
      ls_entry-%param-createdbyuser           = sy-uname.

*-------------------------------------------------------------------
* 1. Customer Item (Debit)
*-------------------------------------------------------------------
      CLEAR ls_item.
*      ls_item-            = 'ITEM1'.
      ls_item-glaccountlineitem = '000001'.
      ls_aritem-customer          = '0012000012'.      " Customer number
      ls_aritem-taxcode           = 'F0'.             " No Tax
*      ls_aritem-taxcountry        = 'IN'.
*      ls_aritem-documentitemtext  = ls_bill-doctor_name.

      " Currency amount for AR item
      CLEAR ls_amt.
      ls_amt-currencyrole              = '00'.
      ls_amt-currency                  = 'INR'.
      ls_amt-journalentryitemamount    = ls_bill-netamt. " Debit
      APPEND ls_amt TO ls_aritem-_currencyamount.

      APPEND ls_aritem TO ls_entry-%param-_aritems.

*-------------------------------------------------------------------
* 2. Customer Item TAX (mandatory, even for F0)
*-------------------------------------------------------------------
*      CLEAR ls_tax.
**      ls_tax-%cid_parent              = 'ITEM1'.
*      ls_tax-taxcode                  = 'F0'.
*      ls_tax-taxcountry               = 'IN'.
*      ls_tax-taxdeterminationdate     = ls_bill-bill_date.
*      ls_tax-taxitemacctgdocitemref   = '000001'.

      " Tax base + Tax amount
*      CLEAR ls_taxamt.
*      ls_taxamt-currencyrole   = '00'.
*      ls_taxamt-currency       = 'INR'.
*      ls_taxamt-taxbaseamount  = ls_bill-netamt.
*      ls_taxamt-taxamount      = '0.00'.
*      APPEND ls_taxamt TO ls_tax-_currencyamount.
*
*      APPEND ls_tax TO ls_entry-%param-_taxitems.

*-------------------------------------------------------------------
* 3. GL Item (Credit)
*-------------------------------------------------------------------
      CLEAR ls_item.
*      ls_item-%cid              = 'ITEM2'.
      ls_item-glaccountlineitem = '000002'.
      ls_item-companycode       = '2000'.
      ls_item-glaccount         = '0050000120'.     " Revenue GL
      ls_item-profitcenter      = '2001-COM'.
      ls_item-taxcode           = 'F0'.
*      ls_item-taxcountry        = 'IN'.
*      ls_item-documentitemtext  = 'Revenue Offset'.

      " Currency amount for GL item (negative = credit)
      CLEAR ls_amt.
      ls_amt-currencyrole              = '00'.
      ls_amt-currency                  = 'INR'.
      ls_amt-journalentryitemamount    = - ls_bill-netamt. " Credit
      APPEND ls_amt TO ls_item-_currencyamount.

      APPEND ls_item TO ls_entry-%param-_glitems.

*-------------------------------------------------------------------
* 4. GL Item TAX (mandatory for Taxes by Item)
*-------------------------------------------------------------------
      CLEAR ls_tax.
*      ls_tax-%cid_parent              = 'ITEM2'.
      ls_tax-glaccountlineitem = '000002'.
      ls_tax-taxcode                  = 'F0'.
      ls_tax-taxcountry               = 'IN'.
      ls_tax-taxdeterminationdate     = ls_bill-bill_date.
      ls_tax-taxitemacctgdocitemref   = '000002'.

      CLEAR ls_taxamt.
      ls_taxamt-currencyrole   = '00'.
      ls_taxamt-currency       = 'INR'.
      ls_taxamt-taxbaseamount  = ls_bill-netamt.
      ls_taxamt-taxamount      = '0.00'.
      APPEND ls_taxamt TO ls_tax-_currencyamount.

      APPEND ls_tax TO ls_entry-%param-_taxitems.

*-------------------------------------------------------------------
* 5. Append to Action Import Table
*-------------------------------------------------------------------
      APPEND ls_entry TO lt_entry.
    ENDLOOP.
*-------------------------------------------------------------------
* 6. Execute Create
*-------------------------------------------------------------------
    IF lt_entry IS NOT INITIAL.
      MODIFY ENTITIES OF i_journalentrytp
      ENTITY journalentry
      EXECUTE post FROM lt_entry
        FAILED   DATA(ls_post_failed)
        REPORTED DATA(ls_post_reported)
        MAPPED   DATA(ls_post_mapped).

      IF ls_post_failed IS NOT INITIAL.
        " Handle errors
        LOOP AT ls_post_reported-journalentry INTO DATA(ls_report).
*        out->write( |CID: { ls_report-%cid } - Error: { ls_report-%msg }| )
          DATA(lv_result) = ls_report-%msg->if_message~get_text( ).
        ENDLOOP.

      ELSE.
        COMMIT ENTITIES BEGIN
        RESPONSE OF i_journalentrytp
        FAILED DATA(lt_commit_failed)
        REPORTED DATA(lt_commit_reported).
        ...
        COMMIT ENTITIES END.

      ENDIF.
      " Mark bills as posted
      LOOP AT ls_post_mapped-journalentry INTO DATA(ls_je_mapped).
        UPDATE zfibill_netram
           SET posted = @abap_true
         WHERE bill_id = @ls_je_mapped-%cid.
      ENDLOOP.

    ENDIF.

  ENDMETHOD.
ENDCLASS.
