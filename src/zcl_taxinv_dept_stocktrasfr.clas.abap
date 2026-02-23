CLASS zcl_taxinv_dept_stocktrasfr DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    METHODS stock_transfer.
ENDCLASS.



CLASS ZCL_TAXINV_DEPT_STOCKTRASFR IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
    TRY.
        stock_transfer( ).
      CATCH cx_root INTO DATA(lx).
        out->write( |Error: { lx->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD stock_transfer.
    DATA lt_items_value TYPE TABLE FOR CREATE i_materialdocumenttp\_materialdocumentitem.
    DATA lt_header      TYPE TABLE FOR CREATE i_materialdocumenttp.
    DATA lt_pohdr       TYPE TABLE FOR CREATE i_purchaseordertp_2.
    DATA lt_poitem      TYPE TABLE FOR CREATE i_purchaseordertp_2\_purchaseorderitem.
    DATA: lt_grn_header TYPE TABLE FOR CREATE i_materialdocumenttp,
          lt_grn_itm    TYPE TABLE FOR CREATE i_materialdocumenttp\_materialdocumentitem.
    DATA : lt_grn_sr  TYPE TABLE FOR CREATE i_materialdocumentitemtp\_serialnumber.

    DATA :lv_error     TYPE string,
          lv_grn_error TYPE string.

    DATA: lo_http_client   TYPE REF TO if_web_http_client,
          lo_request       TYPE REF TO if_web_http_request,
          lo_response      TYPE REF TO if_web_http_response,
          lv_json_request  TYPE string,
          lv_json_response TYPE string,
          lv_po_number     TYPE string.

    "Deep Structure for Purchase Order
    TYPES: BEGIN OF ty_po_item,

             purchaseorderitem         TYPE string,
             material                  TYPE string,
             plant                     TYPE string,
             orderquantity             TYPE i,
             documentcurrency          TYPE string,
             netpriceamount            TYPE decfloat16,
             purchaseorderquantityunit TYPE string,
             storagelocation           TYPE lgort_d,
             batch                     TYPE charg_d,
             accountassignmentcategory TYPE string,
           END OF ty_po_item.

    TYPES: BEGIN OF ty_po_hdr,
             purchaseordertype      TYPE char4,
             companycode            TYPE bukrs,
             purchasingorganization TYPE ekorg,
             purchasinggroup        TYPE ekgrp,
             supplier               TYPE lifnr,
             purchaseorderdate      TYPE string,
             documentcurrency       TYPE char3,
             _purchaseorderitem     TYPE STANDARD TABLE OF ty_po_item WITH EMPTY KEY,
           END OF ty_po_hdr.

    TYPES: BEGIN OF ty_po_resp,
             error         TYPE string,
             purchaseorder TYPE string,
           END OF ty_po_resp.

    TYPES: r_bdate  TYPE RANGE OF zfi_stock_trsfr-issue_date,
           r_billid TYPE RANGE OF zfi_stock_trsfr-pk_issueid.
    DATA : lr_bdate  TYPE r_bdate,
           lr_billid TYPE r_billid.

    DATA: ls_po_hdr  TYPE ty_po_hdr,
          lt_po_item TYPE STANDARD TABLE OF ty_po_item,
          ls_po_item TYPE ty_po_item,
          ls_resp    TYPE ty_po_resp.

    DATA: lt_mapping TYPE /ui2/cl_json=>name_mappings.

    DATA: lv_item TYPE numc5.
    DATA: lt_entry              TYPE TABLE FOR ACTION IMPORT i_journalentrytp~post,
          ls_entry              LIKE LINE OF lt_entry,
          ls_glitem             LIKE LINE OF ls_entry-%param-_glitems,
          ls_aritem             LIKE LINE OF ls_entry-%param-_aritems,
          ls_apitem             LIKE LINE OF ls_entry-%param-_apitems,
          ls_tax                LIKE LINE OF ls_entry-%param-_taxitems,
          ls_tax_withholding    LIKE LINE OF ls_entry-%param-_withholdingtaxitems,
          ls_amount             LIKE LINE OF ls_glitem-_currencyamount,
          ls_tax_amt            LIKE LINE OF ls_tax-_currencyamount,
          ls_tax_witholding_amt LIKE LINE OF ls_tax_withholding-_currencyamount,
          out                   TYPE REF TO  if_oo_adt_classrun_out,
          lv_cid                TYPE abp_behv_cid.

    DATA: lv_fiscal_year   TYPE char4,
          lv_fiscal_period TYPE char3,
          lv_no            TYPE numc5,
          lv_tax_code      TYPE char3,
          lv_total_amount  TYPE p DECIMALS 2,
          lv_tax_val       TYPE p DECIMALS 2,
          lv_taxable       TYPE p DECIMALS 2,
          lv_tot_chek      TYPE p DECIMALS 2,
          lv_tax_sum       TYPE p DECIMALS 2,
          lv_roundoff      TYPE p DECIMALS 2,
          lv_tax_rate      TYPE p DECIMALS 2.

    DATA lv_po_date TYPE string.
    " ----------------------------------------------------------------Tax Invoice --------------------------------------------------



    SELECT * FROM zdepartmet_stock
      WHERE pk_tranid  IN @lr_billid" '1206' "'1212'                             "'18837'
       AND transferdate  IN @lr_bdate  "= '20250825'
        AND transfertype   IN ( 'Invoice'  )
      INTO TABLE @DATA(lt_invoice_stock).

    IF sy-subrc = 0.
      SELECT product,productoldid FROM i_product
        FOR ALL ENTRIES IN @lt_invoice_stock
        WHERE productoldid = @lt_invoice_stock-pk_itemid
        INTO TABLE @DATA(lt_product).

      SELECT SINGLE fiscalyear, fiscalperiod
       FROM i_fisccalendardateforcompcode
       WHERE calendardate = @sy-datum"@lv_date
       INTO (@lv_fiscal_year, @lv_fiscal_period).


      DATA(l_invoice_item) = lt_invoice_stock.
      DATA(lt_cal) = lt_invoice_stock.
      SORT lt_invoice_stock ASCENDING BY pk_tranid.
      DELETE ADJACENT DUPLICATES FROM lt_invoice_stock COMPARING pk_tranid.

      LOOP AT lt_invoice_stock ASSIGNING FIELD-SYMBOL(<fs_inv_stock>).

        IF <fs_inv_stock>-fromcompany = 'ASG HOSPITAL PRIVATE LIMITED' AND  <fs_inv_stock>-tocompany = 'ASG HOSPITAL PRIVATE LIMITED' AND <fs_inv_stock>-fromplant <> <fs_inv_stock>-toplant.
*Output
          TRY.
              lv_cid = to_upper( cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ) ).
            CATCH cx_uuid_error.
              ASSERT 1 = 0.
          ENDTRY.

          CLEAR ls_entry.
          " ... your header data assignment remains the same ...
          ls_entry-%cid = lv_cid.
          ls_entry-%param-companycode             = <fs_inv_stock>-tocompanycode. " '2000'.
          ls_entry-%param-businesstransactiontype = 'RFBU'.
          ls_entry-%param-accountingdocumenttype  = 'DR'.
          ls_entry-%param-postingfiscalperiod     = lv_fiscal_period+1(2).
          ls_entry-%param-taxdeterminationdate = <fs_inv_stock>-transferdate.
          ls_entry-%param-documentdate            = <fs_inv_stock>-transferdate.
          ls_entry-%param-postingdate             = <fs_inv_stock>-transferdate.
*      ls_entry-%param-accountingdocumentheadertext = ls_bill-bill_no. " ls_bill-party_name.
          ls_entry-%param-createdbyuser           = sy-uname.

          "-------------------------------
          " Customer Line (Debit) - Item 1
          "-------------------------------
          CLEAR ls_aritem.
          ls_aritem-glaccountlineitem =   lv_no = '000001'. " Unique item number
          ls_aritem-customer          = |  { <fs_inv_stock>-toplant ALPHA = IN  }   |.
          ls_aritem-businessplace     =  'BH01'. "'MP01'. "ls_bill-business_place. "'MP02'.  " Often required for customer lines
*          ls_aritem-documentitemtext  = ls_bill-doctorname.
          ls_aritem-businesssectioncode =  '1814'. "ls_bill-section_code. "'1832'.
*          ls_aritem-documentitemtext = | { ls_bill-uhid } - { ls_bill-pk_regid } - { ls_bill-patientname } |."  { ls_bill-last_name } |.
*          ls_aritem-assignmentreference  = ls_bill-doctorname .
          ls_aritem-reference1idbybusinesspartner = ''. "ls_bill-billno.
*          ls_aritem-reference2idbybusinesspartner = ls_bill-consumetype.  "| { ls_bill-party_type  }/{ ls_bill-billing_head } |."dept_name.
*          ls_aritem-reference3idbybusinesspartner = ls_bill-formattedbillno.


          LOOP AT lt_cal  ASSIGNING FIELD-SYMBOL(<fs_cal>) WHERE pk_tranid = <fs_inv_stock>-pk_tranid.

            DATA(ls_matnr) = VALUE #(  lt_product[ productoldid = <fs_cal>-pk_itemid ]-product OPTIONAL  ).

            lv_no = lv_no + 1.
            "-------------------------------
            " GL Line (Credit) - Item 2
            "-------------------------------
            CASE <fs_cal>-gstper(2).
              WHEN '18' OR '18.00'.
                lv_tax_code = 'BC'.
                lv_tax_rate = (  <fs_cal>-gstper / 2 ) .
              WHEN '12' OR '12.00'.
                lv_tax_code = 'BB'.
                lv_tax_rate = (  <fs_cal>-gstper / 2 ) .
              WHEN '5' OR '5.00'.
                lv_tax_code = 'I1'.
                lv_tax_rate = (  <fs_cal>-gstper / 2 ) .
            ENDCASE.


            CLEAR ls_glitem.
            ls_glitem-glaccountlineitem = lv_no."'000002'. " <-- MUST BE DIFFERENT from the customer item number
            ls_glitem-companycode       = <fs_inv_stock>-tocompanycode.  "'2000'. " Company code is mandatory for GL lines
            ls_glitem-glaccount         =  '0050000070'.  "<fs_cal>-gl." lv_gl."'0050000120'. " Your revenue or clearing GL account
*          ls_glitem-documentitemtext  = ls_bill-billing_head."'Revenue from TPA'.
            ls_glitem-profitcenter      =  '2037-PHY'. "|{ <fs_inv_stock>-toplant }-PHY|.  " <fs_cal>-profit_center."lv_profitcenter.  "'"2001-COM'.
*            ls_glitem-documentitemtext  = |{ ls_bill-uhid } - { ls_bill-pk_regid } - { ls_bill-patientname } | ."{ ls_bill-last_name } |.
*            ls_glitem-assignmentreference = ls_bill-doctorname .
            ls_glitem-reference1idbybusinesspartner = ''."ls_bill-billno.
*            ls_glitem-reference2idbybusinesspartner = ls_bill-consumetype.
*            ls_glitem-reference3idbybusinesspartner = ls_bill-formattedbillno.
            ls_glitem-material = ls_matnr.
            ls_glitem-quantity = <fs_cal>-issuedqty.
            ls_glitem-baseunit = 'EA'.
            ls_glitem-plant = <fs_cal>-toplant.
            ls_glitem-taxcode = lv_tax_code. "'BB'.
            ls_glitem-taxitemacctgdocitemref = '001'.


            " Assign the amount to the GL line item
            CLEAR ls_amount.
            ls_amount-currencyrole = '00'.
            ls_amount-currency     = 'INR'.
            ls_amount-journalentryitemamount =  ( (  <fs_cal>-mrp * <fs_cal>-issuedqty )  ) * -1 . " <-- CRITICAL: Credit amount must be NEGATIVE.
            APPEND ls_amount TO ls_glitem-_currencyamount.
            APPEND ls_glitem TO ls_entry-%param-_glitems.



            lv_no += 1.
            CLEAR : ls_glitem .
            ls_glitem-glaccountlineitem =  lv_no.           "'000003'.
            ls_glitem-companycode       = <fs_cal>-tocompanycode."'3000'.
            ls_glitem-glaccount = '20600010'.
            ls_glitem-taxcode = lv_tax_code. "'BB'.
            ls_glitem-taxitemacctgdocitemref = '001'.

*            lv_total_amount = lv_total_amount +  ( (  <fs_cal>-mrp * <fs_cal>-issuedqty ) - <fs_cal>-gstamount ).
            lv_total_amount = lv_total_amount + <fs_cal>-netamount.
            lv_tot_chek = lv_tot_chek + ( <fs_cal>-mrp * <fs_cal>-issuedqty ) .
            lv_taxable =   ( <fs_cal>-mrp * <fs_cal>-issuedqty ) ."- <fs_cal>-gstamount.
            lv_tax_val = (  ( lv_taxable * <fs_cal>-gstper ) / 100 ) / 2.
            lv_tax_sum = lv_tax_sum + lv_tax_val .

*            lv_tax_val = lv_tax_val / 2  .

            CLEAR ls_amount.
            ls_amount-currencyrole = '00'.
            ls_amount-currency     = 'INR'.
            ls_amount-journalentryitemamount = lv_tax_val * -1.  "'-42.00'. "'522.52-'."<fs_cal>"-netamt * -1. "ls_bill-netamt * -1. "'1000.00' * -1. " <-- CRITICAL: Credit amount must be NEGATIVE
            APPEND ls_amount TO ls_glitem-_currencyamount.
            APPEND ls_glitem TO ls_entry-%param-_glitems.

            lv_no += 1.
            CLEAR : ls_glitem .
            ls_glitem-glaccountlineitem = lv_no.            " '000004'.
            ls_glitem-companycode       = <fs_cal>-tocompanycode . " '3000'.
            ls_glitem-glaccount = '20600011'.
            ls_glitem-taxcode = lv_tax_code ."'BB'.
            ls_glitem-taxitemacctgdocitemref = '001'.


            CLEAR ls_amount.
            ls_amount-currencyrole = '00'.
            ls_amount-currency     = 'INR'.
            ls_amount-journalentryitemamount = lv_tax_val * -1. "'-42.00'. "'522.52-'."<fs_cal>"-netamt * -1. "ls_bill-netamt * -1. "'1000.00' * -1. " <-- CRITICAL: Credit amount must be NEGATIVE
            APPEND ls_amount TO ls_glitem-_currencyamount.
            APPEND ls_glitem TO ls_entry-%param-_glitems.

            lv_no = lv_no + 1 .
            CLEAR ls_tax .
            ls_tax-glaccountlineitem = lv_no. "'00005'. " lv_no .
            ls_tax-taxcode = lv_tax_code ."'BB'.
            ls_tax-taxcountry = 'IN'.
            ls_tax-taxrate =  lv_tax_rate ."'6.00'.
            ls_tax-taxitemacctgdocitemref = '000003'.
            ls_tax-taxitemclassification = 'JOC'.

            CLEAR ls_tax_amt .
            ls_tax_amt-currency = 'INR'.
            ls_tax_amt-taxbaseamount = ( (  <fs_cal>-mrp * <fs_cal>-issuedqty ) )."- <fs_cal>-gstamount )." '616.00'.
            ls_tax_amt-taxamount =  lv_tax_val.  "'42.00'.
            APPEND ls_tax_amt TO ls_tax-_currencyamount.

            APPEND ls_tax TO ls_entry-%param-_taxitems.

            lv_no += 1.
            CLEAR ls_tax .
            ls_tax-glaccountlineitem = lv_no ."'00006'. "lv_no .
            ls_tax-taxcode =  lv_tax_code ."'BB'.
            ls_tax-taxcountry = 'IN'.
            ls_tax-taxrate = lv_tax_rate."'6.00'.
            ls_tax-taxitemacctgdocitemref = '000004'.
            ls_tax-taxitemclassification = 'JOS'.


            CLEAR ls_tax_amt .
            ls_tax_amt-currency = 'INR'.
            ls_tax_amt-taxbaseamount = (  ( <fs_cal>-mrp * <fs_cal>-issuedqty ) )."- <fs_cal>-gstamount )."'616.00'.
            ls_tax_amt-taxamount = lv_tax_val."'42.00'.
            APPEND ls_tax_amt TO ls_tax-_currencyamount.

            APPEND ls_tax TO ls_entry-%param-_taxitems.


          ENDLOOP.

          lv_no += 1.
          CLEAR : ls_glitem .
          ls_glitem-glaccountlineitem =  lv_no.             "'000003'.
          ls_glitem-companycode       = <fs_inv_stock>-tocompanycode."'3000'.
          ls_glitem-glaccount = '50000131'.
          ls_glitem-profitcenter =  '2037-PHY'. "|{ <fs_inv_stock>-toplant }-PHY|.  "<fs_cal>-profit_center.

          lv_tax_sum = lv_tax_sum * 2 .
          lv_roundoff =  ( lv_tot_chek  + lv_tax_sum ) .

          CLEAR ls_amount.
          ls_amount-currencyrole = '00'.
          ls_amount-currency     = 'INR'.
          ls_amount-journalentryitemamount = ( lv_total_amount - lv_roundoff )   * -1 . " <-- CRITICAL: Credit amount must be NEGATIVE.
          APPEND ls_amount TO ls_glitem-_currencyamount.
          APPEND ls_glitem TO ls_entry-%param-_glitems.


          " Correctly assign the amount to the CUSTOMER line item itself
          CLEAR ls_amount.
          ls_amount-currencyrole = '00'. " Transaction Currency
          ls_amount-currency     = 'INR'.
          ls_amount-journalentryitemamount =  lv_total_amount.

          APPEND ls_amount TO ls_aritem-_currencyamount.
          APPEND ls_aritem TO ls_entry-%param-_aritems.

          APPEND ls_entry TO lt_entry.
          "--------------------------------------------------------
          " 2. Call the Journal Entry Post API
          "--------------------------------------------------------

          IF lt_entry IS NOT INITIAL.
            MODIFY ENTITIES OF i_journalentrytp
            ENTITY journalentry
            EXECUTE post FROM lt_entry
              FAILED   DATA(ls_post_failed)
              REPORTED DATA(ls_post_reported)
              MAPPED   DATA(ls_post_mapped).

            IF ls_post_failed IS NOT INITIAL.
              " Handle errors
              CLEAR lv_error.
              LOOP AT ls_post_reported-journalentry INTO DATA(ls_report).
                DATA(lv_bill_resul) = ls_report-%msg->if_message~get_text( ).
                IF lv_error CS lv_bill_resul .
                ELSE.
                  CONCATENATE lv_error lv_bill_resul INTO lv_error.
                ENDIF.
              ENDLOOP.

              UPDATE zdepartmet_stock
                 SET message = @lv_error
               WHERE pk_tranid  = @<fs_inv_stock>-pk_tranid.

            ELSE.
              COMMIT ENTITIES BEGIN
              RESPONSE OF i_journalentrytp
              FAILED DATA(lt_commit_failed)
              REPORTED DATA(lt_commit_reported).
              ...
              COMMIT ENTITIES END.
              " Mark bills as posted
              LOOP AT lt_commit_reported-journalentry INTO DATA(ls_je_mapped).
                IF ls_je_mapped-accountingdocument IS NOT INITIAL.
                  UPDATE zdepartmet_stock
                     SET posted = @abap_true,
                     output_doc_no = @ls_je_mapped-accountingdocument
                   WHERE pk_tranid = @<fs_inv_stock>-pk_tranid.

                ENDIF.
              ENDLOOP.
            ENDIF.
          ENDIF.

          CLEAR: lv_cid,lt_entry ,ls_entry,lv_total_amount,lv_tot_chek,lv_taxable,lv_tax_val,lv_tax_sum,lv_roundoff,lv_tax_sum,lv_no.
          UNASSIGN <fs_cal> .

          IF ls_je_mapped-accountingdocument IS NOT INITIAL.
*        Input Tax

            TRY.
                lv_cid = to_upper( cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ) ).
              CATCH cx_uuid_error.
                ASSERT 1 = 0.
            ENDTRY.
            CLEAR ls_entry.
            " ... your header data assignment remains the same ...
            ls_entry-%cid = lv_cid.
            ls_entry-%param-companycode             = <fs_inv_stock>-tocompanycode. " '2000'.
            ls_entry-%param-businesstransactiontype = 'RFBU'.
            ls_entry-%param-accountingdocumenttype  = 'KR'.
            ls_entry-%param-postingfiscalperiod     = lv_fiscal_period+1(2).
            ls_entry-%param-taxdeterminationdate = <fs_inv_stock>-transferdate.
            ls_entry-%param-documentdate            = <fs_inv_stock>-transferdate.
            ls_entry-%param-postingdate             = <fs_inv_stock>-transferdate.
            ls_entry-%param-documentreferenceid     = '1234'.

*      ls_entry-%param-accountingdocumentheadertext = ls_bill-bill_no. " ls_bill-party_name.
            ls_entry-%param-createdbyuser           = sy-uname.

            "-------------------------------
            " Supplier Line  - Item 1
            "-------------------------------
            CLEAR ls_apitem .
            ls_apitem-glaccountlineitem = lv_no = 000001.
            ls_apitem-supplier =  |  { <fs_inv_stock>-fromplant ALPHA = IN  }   |.
            ls_apitem-businessplace = 'BH01'.
            ls_apitem-businesssectioncode = '1814'.

            LOOP AT lt_cal  ASSIGNING <fs_cal> WHERE pk_tranid = <fs_inv_stock>-pk_tranid.

              ls_matnr = VALUE #(  lt_product[ productoldid = <fs_cal>-pk_itemid ]-product OPTIONAL  ).

              lv_no = lv_no + 1.
              "-------------------------------
              " GL Line (Credit) - Item 2
              "-------------------------------
              CASE <fs_cal>-gstper.
                WHEN '18'.
                  lv_tax_code = 'AC'.
                  lv_tax_rate = (  <fs_cal>-gstper / 2 ) .
                WHEN '12'.
                  lv_tax_code = 'AB'.
                  lv_tax_rate = (  <fs_cal>-gstper / 2 ) .
                WHEN '5'.
                  lv_tax_code = 'AA'.
                  lv_tax_rate = (  <fs_cal>-gstper / 2 ) .
              ENDCASE.


              CLEAR ls_glitem.
              ls_glitem-glaccountlineitem = lv_no."'000002'. " <-- MUST BE DIFFERENT from the customer item number
              ls_glitem-companycode       = <fs_inv_stock>-tocompanycode.  "'2000'. " Company code is mandatory for GL lines
              ls_glitem-glaccount         =  '0060000110'.  "<fs_cal>-gl." lv_gl."'0050000120'. " Your revenue or clearing GL account
*          ls_glitem-documentitemtext  = ls_bill-billing_head."'Revenue from TPA'.
              ls_glitem-profitcenter      =  '2037-PHY'. "|{ <fs_inv_stock>-toplant }-PHY|.  " <fs_cal>-profit_center."lv_profitcenter.  "'"2001-COM'.
*            ls_glitem-documentitemtext  = |{ ls_bill-uhid } - { ls_bill-pk_regid } - { ls_bill-patientname } | ."{ ls_bill-last_name } |.
*            ls_glitem-assignmentreference = ls_bill-doctorname .
              ls_glitem-reference1idbybusinesspartner = ''."ls_bill-billno.
*            ls_glitem-reference2idbybusinesspartner = ls_bill-consumetype.
*            ls_glitem-reference3idbybusinesspartner = ls_bill-formattedbillno.
              ls_glitem-material = ls_matnr.
              ls_glitem-quantity = <fs_cal>-issuedqty.
              ls_glitem-baseunit = 'EA'.
              ls_glitem-plant = <fs_cal>-toplant.
              ls_glitem-taxcode = lv_tax_code. "'BB'.
              ls_glitem-taxitemacctgdocitemref = '001'.


              " Assign the amount to the GL line item
              CLEAR ls_amount.
              ls_amount-currencyrole = '00'.
              ls_amount-currency     = 'INR'.
              ls_amount-journalentryitemamount =  ( (  <fs_cal>-mrp * <fs_cal>-issuedqty )  )." * -1 . " <-- CRITICAL: Credit amount must be NEGATIVE.
              APPEND ls_amount TO ls_glitem-_currencyamount.
              APPEND ls_glitem TO ls_entry-%param-_glitems.



              lv_no += 1.
              CLEAR : ls_glitem .
              ls_glitem-glaccountlineitem =  lv_no.         "'000003'.
              ls_glitem-companycode       = <fs_cal>-tocompanycode."'3000'.
              ls_glitem-glaccount = '20600020'.
              ls_glitem-taxcode = lv_tax_code. "'BB'.
              ls_glitem-taxitemacctgdocitemref = '001'.

*            lv_total_amount = lv_total_amount +  ( (  <fs_cal>-mrp * <fs_cal>-issuedqty ) - <fs_cal>-gstamount ).
              lv_total_amount = lv_total_amount + <fs_cal>-netamount.
              lv_tot_chek = lv_tot_chek + ( <fs_cal>-mrp * <fs_cal>-issuedqty ) .
              lv_taxable =   ( <fs_cal>-mrp * <fs_cal>-issuedqty ) ."- <fs_cal>-gstamount.
              lv_tax_val = (  ( lv_taxable * <fs_cal>-gstper ) / 100 ) / 2.
              lv_tax_sum = lv_tax_sum + lv_tax_val .

*            lv_tax_val = lv_tax_val / 2  .

              CLEAR ls_amount.
              ls_amount-currencyrole = '00'.
              ls_amount-currency     = 'INR'.
              ls_amount-journalentryitemamount = lv_tax_val ."* -1.  "'-42.00'. "'522.52-'."<fs_cal>"-netamt * -1. "ls_bill-netamt * -1. "'1000.00' * -1. " <-- CRITICAL: Credit amount must be NEGATIVE
              APPEND ls_amount TO ls_glitem-_currencyamount.
              APPEND ls_glitem TO ls_entry-%param-_glitems.

              lv_no += 1.
              CLEAR : ls_glitem .
              ls_glitem-glaccountlineitem = lv_no.          " '000004'.
              ls_glitem-companycode       = <fs_cal>-tocompanycode . " '3000'.
              ls_glitem-glaccount = '20600021'.
              ls_glitem-taxcode = lv_tax_code ."'BB'.
              ls_glitem-taxitemacctgdocitemref = '001'.


              CLEAR ls_amount.
              ls_amount-currencyrole = '00'.
              ls_amount-currency     = 'INR'.
              ls_amount-journalentryitemamount = lv_tax_val ."* -1. "'-42.00'. "'522.52-'."<fs_cal>"-netamt * -1. "ls_bill-netamt * -1. "'1000.00' * -1. " <-- CRITICAL: Credit amount must be NEGATIVE
              APPEND ls_amount TO ls_glitem-_currencyamount.
              APPEND ls_glitem TO ls_entry-%param-_glitems.

              lv_no = lv_no + 1 .
              CLEAR ls_tax .
              ls_tax-glaccountlineitem = lv_no. "'00005'. " lv_no .
              ls_tax-taxcode = lv_tax_code ."'BB'.
              ls_tax-taxcountry = 'IN'.
              ls_tax-taxrate =  lv_tax_rate ."'6.00'.
              ls_tax-taxitemacctgdocitemref = '000003'.
              ls_tax-taxitemclassification = 'JIC'.

              CLEAR ls_tax_amt .
              ls_tax_amt-currency = 'INR'.
              ls_tax_amt-taxbaseamount = ( (  <fs_cal>-mrp * <fs_cal>-issuedqty ) )."- <fs_cal>-gstamount )." '616.00'.
              ls_tax_amt-taxamount =  lv_tax_val.  "'42.00'.
              APPEND ls_tax_amt TO ls_tax-_currencyamount.

              APPEND ls_tax TO ls_entry-%param-_taxitems.

              lv_no += 1.
              CLEAR ls_tax .
              ls_tax-glaccountlineitem = lv_no ."'00006'. "lv_no .
              ls_tax-taxcode =  lv_tax_code ."'BB'.
              ls_tax-taxcountry = 'IN'.
              ls_tax-taxrate = lv_tax_rate."'6.00'.
              ls_tax-taxitemacctgdocitemref = '000004'.
              ls_tax-taxitemclassification = 'JIS'.


              CLEAR ls_tax_amt .
              ls_tax_amt-currency = 'INR'.
              ls_tax_amt-taxbaseamount = (  ( <fs_cal>-mrp * <fs_cal>-issuedqty ) )."- <fs_cal>-gstamount )."'616.00'.
              ls_tax_amt-taxamount = lv_tax_val."'42.00'.
              APPEND ls_tax_amt TO ls_tax-_currencyamount.

              APPEND ls_tax TO ls_entry-%param-_taxitems.


            ENDLOOP.

            lv_no += 1.
            CLEAR : ls_glitem .
            ls_glitem-glaccountlineitem =  lv_no.           "'000003'.
            ls_glitem-companycode       = <fs_inv_stock>-tocompanycode."'3000'.
            ls_glitem-glaccount = '50000131'.
            ls_glitem-profitcenter =  '2037-PHY'. "|{ <fs_inv_stock>-toplant }-PHY|.  "<fs_cal>-profit_center.

            lv_tax_sum = lv_tax_sum * 2 .
            lv_roundoff =  ( lv_tot_chek  + lv_tax_sum ) .

            CLEAR ls_amount.
            ls_amount-currencyrole = '00'.
            ls_amount-currency     = 'INR'.
            ls_amount-journalentryitemamount = ( lv_total_amount - lv_roundoff ) ."  * -1 . " <-- CRITICAL: Credit amount must be NEGATIVE.
            APPEND ls_amount TO ls_glitem-_currencyamount.
            APPEND ls_glitem TO ls_entry-%param-_glitems.


            " Correctly assign the amount to the CUSTOMER line item itself
            CLEAR ls_amount.
            ls_amount-currencyrole = '00'. " Transaction Currency
            ls_amount-currency     = 'INR'.
            ls_amount-journalentryitemamount =  lv_total_amount * -1..

            APPEND ls_amount TO ls_apitem-_currencyamount.
            APPEND ls_apitem TO ls_entry-%param-_apitems.

            APPEND ls_entry TO lt_entry.
            "--------------------------------------------------------
            " 2. Call the Journal Entry Post API
            "--------------------------------------------------------

            IF lt_entry IS NOT INITIAL.
              MODIFY ENTITIES OF i_journalentrytp
              ENTITY journalentry
              EXECUTE post FROM lt_entry
                FAILED   DATA(ls_post_failed_input)
                REPORTED DATA(ls_post_reported_input)
                MAPPED   DATA(ls_post_mapped_input).

              IF ls_post_failed_input IS NOT INITIAL.
                " Handle errors
                CLEAR: lv_error.
                LOOP AT ls_post_reported_input-journalentry INTO DATA(ls_report_input).
                  DATA(lv_result_input) = ls_report_input-%msg->if_message~get_text( ).
                  IF lv_error CS lv_result_input .
                  ELSE.
                    CONCATENATE lv_error lv_result_input INTO lv_error.
                  ENDIF.
                ENDLOOP.

                UPDATE zdepartmet_stock
                   SET message = @lv_error
                 WHERE pk_tranid = @<fs_inv_stock>-pk_tranid.

              ELSE.
                COMMIT ENTITIES BEGIN
                RESPONSE OF i_journalentrytp
                FAILED DATA(lt_commit_failed_input)
                REPORTED DATA(lt_commit_reported_input).
                ...
                COMMIT ENTITIES END.

                " Mark bills as posted
                LOOP AT lt_commit_reported_input-journalentry INTO DATA(ls_je_mapped_input).
                  IF ls_je_mapped_input-accountingdocument IS NOT INITIAL.
                    UPDATE zdepartmet_stock
                       SET posted = @abap_true,
                       input_doc_no = @ls_je_mapped_input-accountingdocument
                     WHERE pk_tranid = @<fs_inv_stock>-pk_tranid.
                  ENDIF.
                ENDLOOP.
              ENDIF.
            ENDIF.
            CLEAR : lt_header,lt_items_value,lt_grn_sr.

*------------------------- Consumption ----------------------------------
            IF ls_je_mapped_input-accountingdocument IS NOT INITIAL.

              APPEND VALUE #( %cid                       = |CID_HEADER_{ 1 }|
                                       goodsmovementcode          = '04'
                                       postingdate                = <fs_inv_stock>-transferdate"sy-datum "'20251003' " ls_bill-billdate
                                       documentdate               =  <fs_inv_stock>-transferdate "'20251201' "sy-datum "'20251003' " ls_bill-billdate
                                       referencedocument          = 'R10'
                                       materialdocumentheadertext = <fs_inv_stock>-formattedtransferno

                                       " --- %control flags ---
                                       %control-goodsmovementcode = cl_abap_behv=>flag_changed
                                       %control-postingdate       = cl_abap_behv=>flag_changed
                                       %control-documentdate      = cl_abap_behv=>flag_changed
                                       %control-referencedocument = cl_abap_behv=>flag_changed
                                       %control-materialdocumentheadertext = cl_abap_behv=>flag_changed )
                              TO lt_header.

              LOOP AT lt_cal ASSIGNING FIELD-SYMBOL(<fs_item>) WHERE pk_tranid = <fs_inv_stock>-pk_tranid.

                DATA(lv_material1) = VALUE #(  lt_product[ productoldid = <fs_item>-pk_itemid ]-product OPTIONAL ).

                APPEND VALUE #(
                    %cid_ref = |CID_HEADER_{ 1 }|
                    %target  = VALUE #( ( %cid                                  = |CID_ITM_{ sy-tabix }|
                                          plant                                 = <fs_item>-fromplant
                                          material                              = lv_material1
                                          goodsmovementtype                     = '301'
                                          storagelocation                       = <fs_item>-fromstorageloc
                                          quantityinentryunit                   = <fs_item>-issuedqty
                                          quantityinbaseunit                    = <fs_item>-issuedqty
                                          entryunit                             = 'EA'
                                          batch                                 = <fs_item>-batchno
                                          issuingorreceivingplant               = <fs_item>-toplant
                                          issuingorreceivingstorageloc          = <fs_item>-tostorageloc
                                          issgorrcvgbatch                       = <fs_item>-batchno
                                          issgorrcvgmaterial                    = lv_material1
*                                      CostCenter                            = <fs_mat_cal>-profit_center
                                          yy1_powgrn_mmi                        = <fs_item>-iolpower
                                          yy1_modelgrn_mmi                      = <fs_item>-iolmodel
                                          yy1_mrp_mmi                           = <fs_item>-mrp
                                          %control-plant                        = cl_abap_behv=>flag_changed
                                          %control-material                     = cl_abap_behv=>flag_changed
                                          %control-goodsmovementtype            = cl_abap_behv=>flag_changed
                                          %control-storagelocation              = cl_abap_behv=>flag_changed
                                          %control-quantityinentryunit          = cl_abap_behv=>flag_changed
                                          %control-entryunit                    = cl_abap_behv=>flag_changed
                                          %control-quantityinbaseunit           = cl_abap_behv=>flag_changed
                                          %control-issuingorreceivingplant      = cl_abap_behv=>flag_changed
                                          %control-issuingorreceivingstorageloc = cl_abap_behv=>flag_changed
                                          %control-issgorrcvgbatch              = cl_abap_behv=>flag_changed
                                          %control-issgorrcvgmaterial           = cl_abap_behv=>flag_changed
                                          %control-batch                        = cl_abap_behv=>flag_changed
                                          %control-yy1_powgrn_mmi               = cl_abap_behv=>flag_changed
                                          %control-yy1_modelgrn_mmi             = cl_abap_behv=>flag_changed
                                          %control-yy1_mrp_mmi                  = cl_abap_behv=>flag_changed
                                          %control-costcenter                   = cl_abap_behv=>flag_changed ) ) )
                       TO lt_items_value.

*            APPEND VALUE #(
*         %cid_ref = |CID_ITM_{ sy-tabix }|
*         %target =  VALUE #(
*                             (  %cid = |CID_SERIAL_{ sy-tabix }|
*                                serialnumber = <fs_item>-batchno
*                                 %control-serialnumber                 = cl_abap_behv=>flag_changed
*                                   ) )  )     TO lt_grn_sr.


              ENDLOOP.


              "---------------------------------------------------------------*
              " 3️⃣ Create Material Document header + items
              "---------------------------------------------------------------*
              MODIFY ENTITIES OF i_materialdocumenttp PRIVILEGED
                     ENTITY materialdocument CREATE FROM lt_header
                     ENTITY materialdocument CREATE BY \_materialdocumentitem FROM lt_items_value
                     ENTITY materialdocumentitem CREATE BY \_serialnumber FROM lt_grn_sr
                     MAPPED   DATA(ls_create_map)
                     FAILED   DATA(ls_create_fail)
                     REPORTED DATA(ls_create_report).

              "---------------------------------------------------------------*
              " 4️⃣ Commit entities
              "---------------------------------------------------------------*
              COMMIT ENTITIES
                     RESPONSE OF i_materialdocumenttp
                     " TODO: variable is assigned but never used (ABAP cleaner)
                     FAILED   DATA(commit_fail)
                     REPORTED DATA(commit_report).

              "---------------------------------------------------------------*
              " 5️⃣ Convert system-generated PIDs to final keys
              "---------------------------------------------------------------*
              CLEAR lv_error.
              LOOP AT commit_report-materialdocumentitem INTO DATA(ls_report_matdoc).
                DATA(lv_result_matdoc) = ls_report_matdoc-%msg->if_message~get_text( ).
                IF lv_error CS lv_result_matdoc .
                ELSE.
                  CONCATENATE lv_error lv_result_matdoc INTO lv_error.
                ENDIF.
              ENDLOOP.

              LOOP AT commit_report-materialdocumentitem ASSIGNING FIELD-SYMBOL(<keys_item11>).
                IF <keys_item11>-materialdocument IS NOT INITIAL.
                  UPDATE zdepartmet_stock
                     SET material_doc = @<keys_item11>-materialdocument
                   WHERE pk_tranid = @<fs_inv_stock>-pk_tranid.
                ELSE.
                  UPDATE zdepartmet_stock
                  SET message = @lv_error
                WHERE pk_tranid = @<fs_inv_stock>-pk_tranid..

                ENDIF.
              ENDLOOP.

              DATA(lv_materialdoc) = <keys_item11>-materialdocument.

              IF lv_materialdoc IS INITIAL.
                ROLLBACK ENTITIES .
              ENDIF.
            ENDIF.
          ENDIF.



        ELSE.  " if the from company and To company are other than ASG then this part of the code will run --------------------

*----------------------------------------Goods Movement 251 ---------------------------------------------------

          APPEND VALUE #( %cid                       = |CID_HEADER_{ 1 }|
                          goodsmovementcode          = '03'
                          postingdate                = <fs_inv_stock>-transferdate"sy-datum "'20251003' " ls_bill-billdate
                          documentdate               = <fs_inv_stock>-transferdate"sy-datum "'20251003' " ls_bill-billdate
                          referencedocument          = 'R10'
                          materialdocumentheadertext = <fs_inv_stock>-formattedtransferno

                          " --- %control flags ---
                          %control-goodsmovementcode = cl_abap_behv=>flag_changed
                          %control-postingdate       = cl_abap_behv=>flag_changed
                          %control-documentdate      = cl_abap_behv=>flag_changed
                          %control-referencedocument = cl_abap_behv=>flag_changed
                          %control-materialdocumentheadertext = cl_abap_behv=>flag_changed )
                 TO lt_header.

          LOOP AT l_invoice_item ASSIGNING FIELD-SYMBOL(<fs_inv_item>) WHERE pk_tranid = <fs_inv_stock>-pk_tranid.

            DATA(lv_material) = VALUE #(  lt_product[ productoldid = <fs_inv_item>-pk_itemid ]-product OPTIONAL ).

            APPEND VALUE #( %cid_ref = |CID_HEADER_{ 1 }|
                            %target  = VALUE #( ( %cid                                  = |CID_ITM_{ sy-tabix }|
                                                  plant                                 = <fs_inv_item>-fromplant
                                                  material                              = lv_material
                                                  goodsmovementtype                     = '251'
                                                  storagelocation                       = <fs_inv_item>-fromstorageloc
                                                  quantityinentryunit                   = <fs_inv_item>-issuedqty
                                                  quantityinbaseunit                    = <fs_inv_item>-issuedqty
                                                  entryunit                             = 'EA'
                                                  batch                                 = <fs_inv_item>-batchno
                                                  yy1_powgrn_mmi                        = <fs_inv_item>-iolpower
                                                  yy1_modelgrn_mmi                      = <fs_inv_item>-iolmodel
                                                     yy1_mrp_mmi                           = <fs_inv_item>-mrp
                                                  %control-plant                        = cl_abap_behv=>flag_changed
                                                  %control-material                     = cl_abap_behv=>flag_changed
                                                  %control-goodsmovementtype            = cl_abap_behv=>flag_changed
                                                  %control-storagelocation              = cl_abap_behv=>flag_changed
                                                  %control-quantityinentryunit          = cl_abap_behv=>flag_changed
                                                  %control-entryunit                    = cl_abap_behv=>flag_changed
                                                  %control-quantityinbaseunit           = cl_abap_behv=>flag_changed
                                                  %control-batch                        = cl_abap_behv=>flag_changed
                                                  %control-yy1_powgrn_mmi               = cl_abap_behv=>flag_changed
                                                  %control-yy1_mrp_mmi                  = cl_abap_behv=>flag_changed
                                                  %control-yy1_modelgrn_mmi             = cl_abap_behv=>flag_changed ) ) )
                   TO lt_items_value.


            IF <fs_inv_item>-fromstoredeptname CS 'IOL'.

              APPEND VALUE #(
             %cid_ref = |CID_ITM_{ sy-tabix }|
             %target =  VALUE #(
                                 (  %cid = |CID_SERIAL_{ sy-tabix }|
                                    serialnumber = <fs_inv_item>-batchno
                                     %control-serialnumber                 = cl_abap_behv=>flag_changed
                                       ) )  )     TO lt_grn_sr.

            ENDIF.


          ENDLOOP.

          "---------------------------------------------------------------*
          " 3️⃣ Create Material Document header + items
          "---------------------------------------------------------------*
          MODIFY ENTITIES OF i_materialdocumenttp PRIVILEGED
                 ENTITY materialdocument CREATE FROM lt_header
                 ENTITY materialdocument CREATE BY \_materialdocumentitem FROM lt_items_value
                 ENTITY materialdocumentitem CREATE BY \_serialnumber  FROM lt_grn_sr
                 MAPPED   DATA(ls_create_mapped)
                 FAILED   DATA(ls_create_failed)
                 REPORTED DATA(ls_create_reported).

          "---------------------------------------------------------------*
          " 4️⃣ Commit entities
          "---------------------------------------------------------------*
          COMMIT ENTITIES
                 RESPONSE OF i_materialdocumenttp
                 FAILED   DATA(commit_failed)
                 REPORTED DATA(commit_reported).

          "---------------------------------------------------------------*
          " 5️⃣ Convert system-generated PIDs to final keys
          "---------------------------------------------------------------*
          CLEAR lv_error.
          LOOP AT commit_reported-materialdocumentitem INTO DATA(ls_report1).
            DATA(lv_result) = ls_report1-%msg->if_message~get_text( ).
            IF lv_error CS lv_result .
            ELSE.
              CONCATENATE lv_error lv_result INTO lv_error.
            ENDIF.
          ENDLOOP.

          LOOP AT commit_reported-materialdocumentitem ASSIGNING FIELD-SYMBOL(<keys_item>).
            IF <keys_item>-materialdocument IS NOT INITIAL.
              UPDATE zdepartmet_stock
                 SET material_doc = @<keys_item>-materialdocument
               WHERE pk_tranid = @<fs_inv_stock>-pk_tranid.
            ELSE.
              UPDATE zdepartmet_stock
              SET message = @lv_error
            WHERE pk_tranid = @<fs_inv_stock>-pk_tranid.
            ENDIF.
          ENDLOOP.
          DATA(lv_material_doc) = <keys_item>-materialdocument .

          IF lv_material_doc IS INITIAL.
            ROLLBACK ENTITIES .
          ENDIF.
*---------------------------------------- PO Creation -------------------------------------------------------

          CASE <fs_inv_stock>-fromstoredeptname+4(10).
            WHEN 'Pharmacy' OR 'PHARMACY' OR 'OPD' OR 'OT'.
              DATA(l_order_type) = 'ZPHA'.
            WHEN 'IOL'.
              l_order_type = 'ZIOL'.
          ENDCASE.

          IF lv_material_doc IS NOT INITIAL.
            lv_po_date = |{ <fs_inv_stock>-transferdate(4) }-{ <fs_inv_stock>-transferdate+4(2) }-{ <fs_inv_stock>-transferdate+6(2) }|.

            ls_po_hdr-purchaseordertype       = l_order_type. "'ZPHA'.
            ls_po_hdr-companycode             = <fs_inv_stock>-tocompanycode.
            ls_po_hdr-purchasingorganization  = <fs_inv_stock>-tocompanycode.
            ls_po_hdr-purchasinggroup         = '001'.
            ls_po_hdr-supplier                = <fs_inv_stock>-fromplant .
            ls_po_hdr-purchaseorderdate       = lv_po_date."'2025-12-01'.   "YYYYMMDD format for API
            ls_po_hdr-documentcurrency        = 'INR'.

            CLEAR lv_item.
            LOOP AT l_invoice_item ASSIGNING FIELD-SYMBOL(<f_itm>) WHERE pk_tranid = <fs_inv_stock>-pk_tranid.
              lv_item +=  10 .
              CLEAR : lv_material.
              lv_material = VALUE #(  lt_product[ productoldid = <f_itm>-pk_itemid ]-product OPTIONAL ).
              " Item
              ls_po_item-purchaseorderitem         = lv_item .
              ls_po_item-material                  = lv_material.
              ls_po_item-plant                     = <f_itm>-toplant.
              ls_po_item-orderquantity             = <f_itm>-issuedqty.
              ls_po_item-netpriceamount            = <f_itm>-netamount.
              ls_po_item-documentcurrency          = 'INR'.
              ls_po_item-purchaseorderquantityunit = 'EA'.
              ls_po_item-storagelocation           = <f_itm>-tostorageloc.
              ls_po_item-batch                     = <f_itm>-batchno .
              ls_po_item-accountassignmentcategory = ''.

              APPEND ls_po_item TO ls_po_hdr-_purchaseorderitem.

            ENDLOOP.

            lt_mapping = VALUE #(
                                   ( abap = 'PURCHASEORDERTYPE' json = 'PurchaseOrderType' )
                                   ( abap = 'COMPANYCODE' json = 'CompanyCode' )
                                   ( abap = 'PURCHASINGORGANIZATION' json = 'PurchasingOrganization' )
                                   ( abap = 'PURCHASINGGROUP' json = 'PurchasingGroup' )
                                   ( abap = 'SUPPLIER' json = 'Supplier' )
                                   ( abap = 'PURCHASEORDERDATE'  json = 'PurchaseOrderDate'  )
                                   ( abap = 'DOCUMENTCURRENCY' json = 'DocumentCurrency' )
                                   ( abap = '_PURCHASEORDERITEM' json = '_PurchaseOrderItem'  )
                                   ( abap = 'PURCHASEORDERITEM' json = 'PurchaseOrderItem' )
                                   ( abap = 'MATERIAL' json = 'Material' )
                                   ( abap = 'PLANT'  json = 'Plant'  )
                                   ( abap = 'ORDERQUANTITY'  json = 'OrderQuantity'  )
                                   ( abap = 'NETPRICEAMOUNT'  json = 'NetPriceAmount'  )
                                   ( abap =  'PURCHASEORDERQUANTITYUNIT' json = 'PurchaseOrderQuantityUnit' )
                                   ( abap = 'STORAGELOCATION'  json = 'StorageLocation' )
                                   ( abap = 'BATCH' json = 'Batch' )
                                   ( abap = 'ACCOUNTASSIGNMENTCATEGORY'  json =  'AccountAssignmentCategory' )
                                    ).


            /ui2/cl_json=>serialize(
              EXPORTING
                data             =  ls_po_hdr
                name_mappings  = lt_mapping
              RECEIVING
                r_json           = lv_json_request
            ).
            DATA lv_url TYPE string.
            IF sy-sysid = 'AMO'.
              lv_url = 'https://my426754.s4hana.cloud.sap:443/sap/opu/odata4/sap/api_purchaseorder_2/srvd_a2x/sap/purchaseorder/0001/PurchaseOrder'      .
            ELSEIF sy-sysid = 'B48'.
              lv_url = 'https://my428153.s4hana.cloud.sap:443/sap/opu/odata4/sap/api_purchaseorder_2/srvd_a2x/sap/purchaseorder/0001/PurchaseOrder' .
            ELSE.
              lv_url = 'https://my430108.s4hana.cloud.sap:443/sap/opu/odata4/sap/api_purchaseorder_2/srvd_a2x/sap/purchaseorder/0001/PurchaseOrder'.
            ENDIF.


            TRY.
                cl_http_destination_provider=>create_by_url(
                  EXPORTING
                    i_url              = lv_url
                  RECEIVING
                    r_http_destination = DATA(lv_des)
                ).
              CATCH cx_http_dest_provider_error.
                "handle exception
            ENDTRY.

            TRY.
                lo_http_client = cl_web_http_client_manager=>create_by_http_destination( i_destination = lv_des ).
              CATCH cx_web_http_client_error.
                "handle exception
            ENDTRY.

*          ---Adding headers

            DATA(lo_web_http_request) = lo_http_client->get_http_request( ).
            lo_web_http_request->set_header_fields( VALUE #(
         (  name = 'config_authType' value = 'Basic' )
         (  name = 'Accept' value = 'application/json' )
         (  name = 'x-csrf-token' value = 'fetch' )
             ) ).

            IF sy-sysid = 'AMO'.
              lo_web_http_request->set_authorization_basic(
                EXPORTING
                  i_username = 'CUST_INTERFACE'
                  i_password = '~k//QlJP3r-eXx$#z6J7pjTZcuSi9U9L(BEr6{uw'  ).

            ELSEIF sy-sysid = 'B48'. .
              lo_web_http_request->set_authorization_basic(
                EXPORTING
                  i_username = 'INTERFACE'
                  i_password = '{<5tVScAM~[j72w+M%hbH$<6cUacZ>&mT-(4j5rz'   ).
            ELSE.
              lo_web_http_request->set_authorization_basic(
               EXPORTING
                 i_username = 'PRD_INTERFACE'
                 i_password = 'Sl&SlT[mtTnKo@s8ddx>CRg%\TE8RmiNnuwtAGbu'   ).

            ENDIF.

            TRY.
                lo_response = lo_http_client->execute( i_method = if_web_http_client=>get ).
              CATCH  cx_web_http_client_error.
            ENDTRY.
            DATA(lv_csrf_token) = lo_response->get_header_field( i_name = 'x-csrf-token '  ).

            lo_web_http_request = lo_http_client->get_http_request( ).
            lo_web_http_request->set_header_fields( VALUE #(
              ( name = 'Content-Type' value = 'application/json' )
              ( name = 'Accept' value = 'application/json' )
             (  name = 'x-csrf-token' value = lv_csrf_token   ) ) ).

            IF sy-sysid = 'AMO'.
              lo_web_http_request->set_authorization_basic(
               EXPORTING
                 i_username = 'CUST_INTERFACE'
                 i_password = '~k//QlJP3r-eXx$#z6J7pjTZcuSi9U9L(BEr6{uw'  ).

            ELSEIF sy-sysid = 'B48'. .
              lo_web_http_request->set_authorization_basic(
                EXPORTING
                  i_username = 'INTERFACE'
                  i_password = '{<5tVScAM~[j72w+M%hbH$<6cUacZ>&mT-(4j5rz'   ).
            ELSE.
              lo_web_http_request->set_authorization_basic(
                           EXPORTING
                             i_username = 'PRD_INTERFACE'
                             i_password = 'Sl&SlT[mtTnKo@s8ddx>CRg%\TE8RmiNnuwtAGbu'   ).

            ENDIF.


            lo_web_http_request->set_text(
              EXPORTING
                i_text   =  lv_json_request  ).

*---set request method and execute request
            TRY.
                lo_response = lo_http_client->execute(
                                               EXPORTING
                                                 i_method      = if_web_http_client=>post

                                             ).
              CATCH cx_web_http_client_error.
                "handle exception
            ENDTRY.
            lv_json_response = lo_response->get_text( ).
            DATA(status) = lo_response->get_status( ).

            IF status-code = '201' .

              TRY.
                  /ui2/cl_json=>deserialize(
                    EXPORTING json = lv_json_response
                    CHANGING  data = ls_resp
                  ).
                CATCH cx_root INTO DATA(lx_error).
              ENDTRY.

            ELSE.
              TRY.
                  /ui2/cl_json=>deserialize(
                    EXPORTING json = lv_json_response
                    CHANGING  data = ls_resp
                  ).
                CATCH cx_root INTO lx_error.
              ENDTRY.

              UPDATE zdepartmet_stock
               SET message = @lv_json_response
             WHERE pk_tranid = @<fs_inv_stock>-pk_tranid.

            ENDIF.
            " ------------------------------------------------------------------- GRN -----------------------------------------------------
            IF ls_resp-purchaseorder IS NOT INITIAL.

              APPEND VALUE #( %cid                       = |CID_HEADER_{ 1 }|
                                       goodsmovementcode          = '01'
                                       postingdate                = <fs_inv_stock>-transferdate"sy-datum "'20251003' " ls_bill-billdate
                                       documentdate               = <fs_inv_stock>-transferdate"sy-datum "'20251003' " ls_bill-billdate
                                       referencedocument          = 'R01'
                                       materialdocumentheadertext = <fs_inv_stock>-formattedtransferno

                                       " --- %control flags ---
                                       %control-goodsmovementcode = cl_abap_behv=>flag_changed
                                       %control-postingdate       = cl_abap_behv=>flag_changed
                                       %control-documentdate      = cl_abap_behv=>flag_changed
                                       %control-referencedocument = cl_abap_behv=>flag_changed )
                              TO lt_grn_header.


              CLEAR lv_item .
              LOOP AT l_invoice_item ASSIGNING FIELD-SYMBOL(<fs_grn_inv_item>) WHERE pk_tranid = <fs_inv_stock>-pk_tranid.
                lv_item += 10.
                CLEAR lv_material.
                lv_material = VALUE #(  lt_product[ productoldid = <fs_grn_inv_item>-pk_itemid ]-product OPTIONAL ).

                APPEND VALUE #( %cid_ref = |CID_HEADER_{ 1 }|
                                %target  = VALUE #( ( %cid                                  = |CID_ITM_{ sy-tabix }|
                                                      plant                                 = <fs_grn_inv_item>-toplant
                                                      goodsmovementtype                     = '101'
                                                      storagelocation                       = <fs_grn_inv_item>-tostorageloc
                                                      quantityinentryunit                   = <fs_grn_inv_item>-issuedqty
                                                      quantityinbaseunit                    = <fs_grn_inv_item>-issuedqty
                                                      entryunit                             = 'EA'
                                                      goodsmovementrefdoctype               = 'B'
                                                      purchaseorder                         = ls_resp-purchaseorder
                                                      purchaseorderitem                     = lv_item
                                                      yy1_powgrn_mmi                        = <fs_grn_inv_item>-iolpower
                                                      yy1_modelgrn_mmi                      = <fs_grn_inv_item>-iolmodel
                                                      yy1_mrp_mmi                           = <fs_grn_inv_item>-mrp
                                                      %control-plant                        = cl_abap_behv=>flag_changed
                                                      %control-goodsmovementtype            = cl_abap_behv=>flag_changed
                                                      %control-storagelocation              = cl_abap_behv=>flag_changed
                                                      %control-quantityinentryunit          = cl_abap_behv=>flag_changed
                                                      %control-quantityinbaseunit           = cl_abap_behv=>flag_changed
                                                      %control-goodsmovementrefdoctype      = cl_abap_behv=>flag_changed
                                                      %control-entryunit                    = cl_abap_behv=>flag_changed
                                                      %control-purchaseorder               = cl_abap_behv=>flag_changed
                                                      %control-purchaseorderitem           = cl_abap_behv=>flag_changed
                                                      %control-yy1_powgrn_mmi              = cl_abap_behv=>flag_changed
                                                      %control-yy1_modelgrn_mmi            = cl_abap_behv=>flag_changed
                                                      %control-yy1_mrp_mmi                 = cl_abap_behv=>flag_changed
                                                      ) ) )
                       TO lt_grn_itm.


                IF <fs_grn_inv_item>-fromstoredeptname CS 'IOL'.
                  CLEAR lt_grn_sr .
                  APPEND VALUE #(
                 %cid_ref = |CID_ITM_{ sy-tabix }|
                 %target =  VALUE #(
                                     (  %cid = |CID_SERIAL_{ sy-tabix }|
                                        serialnumber = <fs_grn_inv_item>-batchno
                                         %control-serialnumber                 = cl_abap_behv=>flag_changed
                                           ) )  )     TO lt_grn_sr.

                ENDIF.


              ENDLOOP.

              "---------------------------------------------------------------*
              " 3️⃣ Create Material Document header + items
              "---------------------------------------------------------------*
              MODIFY ENTITIES OF i_materialdocumenttp PRIVILEGED
                     ENTITY materialdocument CREATE FROM lt_grn_header
                     ENTITY materialdocument CREATE BY \_materialdocumentitem FROM lt_grn_itm
                     ENTITY materialdocumentitem CREATE BY \_serialnumber FROM lt_grn_sr
                     MAPPED   DATA(ls_grn_create_mapped)
                     FAILED   DATA(ls_grn_create_failed)
                     REPORTED DATA(ls_grn_create_reported).

              "---------------------------------------------------------------*
              " 4️⃣ Commit entities
              "---------------------------------------------------------------*
              COMMIT ENTITIES
                     RESPONSE OF i_materialdocumenttp
                     FAILED   DATA(grn_commit_failed)
                     REPORTED DATA(grn_commit_reported).

              "---------------------------------------------------------------*
              " 5️⃣ Convert system-generated PIDs to final keys
              "---------------------------------------------------------------*
              LOOP AT grn_commit_reported-materialdocumentitem INTO DATA(ls_grn_report).
                DATA(lv_grn_result) = ls_grn_report-%msg->if_message~get_text( ).
                IF lv_grn_error  CS lv_grn_result .
                ELSE.
                  CONCATENATE lv_grn_error lv_grn_result INTO lv_grn_error.
                ENDIF.
              ENDLOOP.

              LOOP AT grn_commit_reported-materialdocument ASSIGNING FIELD-SYMBOL(<grn_keys_item>).
                IF <grn_keys_item>-materialdocument IS NOT INITIAL.
                  UPDATE zdepartmet_stock
                     SET grn_doc = @<grn_keys_item>-materialdocument,
                         po_no = @ls_resp-purchaseorder
                   WHERE pk_tranid = @<fs_inv_stock>-pk_tranid.
                ELSE.
                  UPDATE zdepartmet_stock
                  SET message = @lv_error
                WHERE pk_tranid = @<fs_inv_stock>-pk_tranid.
                ENDIF.
              ENDLOOP.

              DATA(lv_grn_doc) = <grn_keys_item>-materialdocument.

              IF lv_grn_doc IS INITIAL.
                ROLLBACK ENTITIES .
              ENDIF.

            ENDIF.

          ENDIF.
        ENDIF.
        CLEAR : ls_entry ,lt_entry,ls_post_failed,ls_post_reported,
                ls_post_mapped,lt_commit_failed,lt_commit_reported,
                ls_post_failed_input, ls_post_reported_input,ls_post_mapped_input,
                lt_commit_failed_input,lt_commit_reported_input,lt_header,lt_items_value,
                ls_create_map,ls_create_fail,ls_create_report,commit_fail,commit_report,
                lt_grn_sr,ls_create_mapped,ls_create_failed,ls_create_reported,
                commit_failed,commit_reported,ls_po_hdr,ls_po_item,status,lv_json_request,
                lv_json_response,ls_grn_create_mapped,ls_grn_create_failed,ls_grn_create_reported,
                grn_commit_failed,grn_commit_reported,lv_material_doc,lv_grn_doc.

      ENDLOOP.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
