CLASS zcl_b2b_customertogl_pharmacy DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .
  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS post_customer_to_gl.
ENDCLASS.



CLASS ZCL_B2B_CUSTOMERTOGL_PHARMACY IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
    TRY.
        post_customer_to_gl(  ).
*        out->write( |Customer → GL posting finished successfully| ).
      CATCH cx_root INTO DATA(lx).
        out->write( |Error: { lx->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD post_customer_to_gl.
    TYPES: BEGIN OF ty_cal,
             bill_id       TYPE zfibill_netram-bill_id,
             customer      TYPE char10,
             gl            TYPE char10,
             profit_center TYPE char30,
             netamt        TYPE zfibill_netram-netamt,
             dept_name     TYPE zfibill_netram-dept_name,
             old_material  TYPE char40,
             tax_amt       TYPE zfi_phrmacy_bill-taxamount, "char10,
             batch         TYPE char10,
             quantity      TYPE menge_d,
             plant         TYPE werks_d,
             storage_loc   TYPE lgort_d,
             tax_code      TYPE char5,
             mrp           TYPE zfi_phrmacy_bill-mrp,
             total_gst     TYPE zfi_phrmacy_bill-bill_gstamount,
           END OF ty_cal.

    TYPES: r_bdate  TYPE RANGE OF zfi_phrmacy_bill-billdate,
           r_billid TYPE RANGE OF zfi_phrmacy_bill-fk_billid.

    DATA: lt_cal TYPE TABLE OF ty_cal,
          ls_cal TYPE ty_cal.


    DATA: lt_entry              TYPE TABLE FOR ACTION IMPORT i_journalentrytp~post,
          ls_entry              LIKE LINE OF lt_entry,
          ls_glitem             LIKE LINE OF ls_entry-%param-_glitems,
          ls_aritem             LIKE LINE OF ls_entry-%param-_aritems,
          ls_tax                LIKE LINE OF ls_entry-%param-_taxitems,
          ls_tax_withholding    LIKE LINE OF ls_entry-%param-_withholdingtaxitems,
          ls_amount             LIKE LINE OF ls_glitem-_currencyamount,
          ls_tax_amt            LIKE LINE OF ls_tax-_currencyamount,
          ls_tax_witholding_amt LIKE LINE OF ls_tax_withholding-_currencyamount,
          out                   TYPE REF TO  if_oo_adt_classrun_out,
          lv_cid                TYPE abp_behv_cid,
          lv_error              TYPE string.

    DATA: lv_date          TYPE sy-datum,
          lv_fiscal_year   TYPE char4,
          lv_fiscal_period TYPE char3,
          lv_total_amount  TYPE p DECIMALS 2,
          lv_tax_val       TYPE p DECIMALS 2,
          lv_taxable       TYPE p DECIMALS 2,
          lv_tax_sum       TYPE p DECIMALS 2,
          lv_roundoff      TYPE p DECIMALS 2,
          lv_tax_rate      TYPE p DECIMALS 2,
          lt_count         TYPE TABLE OF zfi_phrmacy_bill,
          lv_no            TYPE numc5,
          lv_tax_code      TYPE char3.
    CONSTANTS: lv_val    TYPE char6  VALUE '000001'.
    DATA:         lv_posted TYPE char1 VALUE ''.
    DATA : lr_bdate  TYPE r_bdate,
           lr_billid TYPE r_billid.
    DATA : lt_items_value TYPE TABLE FOR CREATE i_materialdocumenttp\_materialdocumentitem,
           lt_header      TYPE TABLE FOR CREATE i_materialdocumenttp.
    DATA: lt_grn_header TYPE TABLE FOR CREATE i_materialdocumenttp,
          lt_grn_itm    TYPE TABLE FOR CREATE i_materialdocumenttp\_materialdocumentitem.
    DATA : lt_grn_sr  TYPE TABLE FOR CREATE i_materialdocumentitemtp\_serialnumber.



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

    DATA: ls_po_hdr  TYPE ty_po_hdr,
          lt_po_item TYPE STANDARD TABLE OF ty_po_item,
          ls_po_item TYPE ty_po_item,
          ls_resp    TYPE ty_po_resp.

    DATA: lt_mapping TYPE /ui2/cl_json=>name_mappings.

    DATA: lv_item TYPE numc5.
    DATA: lv_grn_error TYPE string,
          lv_po_date   TYPE string.
    "--------------------------------------------------------
    " 1. Read from your Z table (unposted customer bills)
    "--------------------------------------------------------

*    -------------------------------------------------------- B2B -------------------------------------------------
    SELECT * FROM zfi_phrmacy_bill
      WHERE  posted = @lv_posted
      AND   billdate IN @lr_bdate
      AND salesinvoicetype = 'B2B'
      AND  fk_billid IN  @lr_billid "( '431178' ) "'352329' , '352330' ,'431178'
      INTO TABLE @DATA(lt_bills) ."UP TO 1 ROWS.
    IF sy-subrc =  0.
      DATA(lt_bill_items) = lt_bills.
      SORT lt_bills BY fk_billid ASCENDING .
      DELETE ADJACENT DUPLICATES FROM lt_bills COMPARING fk_billid.

      SELECT SINGLE fiscalyear, fiscalperiod
        FROM i_fisccalendardateforcompcode
        WHERE calendardate = @sy-datum"@lv_date
        INTO (@lv_fiscal_year, @lv_fiscal_period).

      SELECT * FROM zfi_tpa_cus_map INTO TABLE @DATA(lt_tpa).

      LOOP AT lt_bills ASSIGNING FIELD-SYMBOL(<fs_biils>).
        SELECT * FROM zfi_phrmacy_bill WHERE fk_billid = @<fs_biils>-fk_billid INTO TABLE @DATA(lt_netram) .
        LOOP AT lt_netram ASSIGNING FIELD-SYMBOL(<fs_net>) .
          ls_cal-gl = '50000050'.  " Revenue Pharmacy
          CONCATENATE <fs_net>-plant '-' 'PHY' INTO DATA(lv_profitcenter).
          ls_cal-profit_center = lv_profitcenter.
          ls_cal-bill_id  = <fs_net>-fk_billid.
          ls_cal-netamt = <fs_net>-mrp.
          ls_cal-old_material = <fs_net>-pk_itemid.
          ls_cal-tax_amt = <fs_net>-taxamount .
          ls_cal-quantity = <fs_net>-qty .
          ls_cal-tax_code = <fs_net>-gstrate.
          ls_cal-total_gst = <fs_net>-bill_gstamount.
          ls_cal-mrp = <fs_net>-mrp.
          ls_cal-batch = <fs_net>-batchno.
          COLLECT ls_cal INTO lt_cal.
          CLEAR ls_cal.
        ENDLOOP.
      ENDLOOP.

      SELECT product,productoldid FROM i_product  FOR ALL ENTRIES IN @lt_cal WHERE productoldid = @lt_cal-old_material INTO TABLE @DATA(lt_product) .


      LOOP AT lt_bills INTO DATA(ls_bill).

        TRY.
            lv_cid = to_upper( cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ) ).
          CATCH cx_uuid_error.
            ASSERT 1 = 0.
        ENDTRY.

        CLEAR ls_entry.
        " ... your header data assignment remains the same ...
        ls_entry-%cid = lv_cid.
        ls_entry-%param-companycode             = ls_bill-company_code. " '2000'.
        ls_entry-%param-businesstransactiontype = 'RFBU'.
        ls_entry-%param-accountingdocumenttype  = 'DR'.
        ls_entry-%param-postingfiscalperiod     = lv_fiscal_period+1(2).
        ls_entry-%param-taxdeterminationdate = ls_bill-billdate.
        ls_entry-%param-documentdate            = ls_bill-billdate.
        ls_entry-%param-postingdate             = ls_bill-billdate.
*      ls_entry-%param-accountingdocumentheadertext = ls_bill-bill_no. " ls_bill-party_name.
        ls_entry-%param-createdbyuser           = sy-uname.

        "-------------------------------
        " Customer Line (Debit) - Item 1
        "-------------------------------
        CLEAR ls_aritem.
        ls_aritem-glaccountlineitem =   lv_no = '000001'. " Unique item number
        IF ls_bill-consumetype = 'MSO-PHARMACY' OR ls_bill-consumetype = 'MSO-IOL' OR ls_bill-consumetype = 'MSO-Pharmacy'.
          ls_aritem-customer          =  '18000111'."VALUE #( lt_tpa[  party_name = ls_bill-consumetype  ]-sap_cust_code OPTIONAL ). "'0012000012'. " Your customer number
        ELSEIF ls_bill-consumetype = 'ASG-PHARMACY' OR ls_bill-consumetype = 'ASG-Pharmacy'.
          ls_aritem-customer          =  '18000111'."VALUE #( lt_tpa[  party_name = ls_bill-consumetype  ]-sap_cust_code OPTIONAL ). "'0012000012'. " Your customer number
        ENDIF.
        ls_aritem-businessplace     = ls_bill-business_place. "'MP02'.  " Often required for customer lines
        ls_aritem-documentitemtext  = ls_bill-doctorname.
        ls_aritem-businesssectioncode = ls_bill-section_code. "'1832'.
        ls_aritem-documentitemtext = | { ls_bill-uhid } - { ls_bill-pk_regid } - { ls_bill-patientname } |."  { ls_bill-last_name } |.
        ls_aritem-assignmentreference  = ls_bill-doctorname .
        ls_aritem-reference1idbybusinesspartner = ''. "ls_bill-billno.
        ls_aritem-reference2idbybusinesspartner = ls_bill-consumetype.  "| { ls_bill-party_type  }/{ ls_bill-billing_head } |."dept_name.
        ls_aritem-reference3idbybusinesspartner = ls_bill-formattedbillno.


        LOOP AT lt_cal  ASSIGNING FIELD-SYMBOL(<fs_cal>) WHERE bill_id = ls_bill-fk_billid.

          DATA(ls_matnr) = VALUE #(  lt_product[ productoldid = <fs_cal>-old_material ]-product OPTIONAL  ).

          lv_no = lv_no + 1.
          "-------------------------------
          " GL Line (Credit) - Item 2
          "-------------------------------
          CASE <fs_cal>-tax_code.
            WHEN '18.00' OR '18'.
              lv_tax_code = 'BC'.
              lv_tax_rate = (  <fs_cal>-tax_code / 2 ) .
            WHEN '12.00' OR '12'.
              lv_tax_code = 'BB'.
              lv_tax_rate = (  <fs_cal>-tax_code / 2 ) .
            WHEN '5.00' OR '5'.
              lv_tax_code = 'I1'.
              lv_tax_rate = (  <fs_cal>-tax_code / 2 ) .
          ENDCASE.


          CLEAR ls_glitem.
          ls_glitem-glaccountlineitem = lv_no."'000002'. " <-- MUST BE DIFFERENT from the customer item number
          ls_glitem-companycode       = ls_bill-company_code.  "'2000'. " Company code is mandatory for GL lines
          ls_glitem-glaccount         = <fs_cal>-gl." lv_gl."'0050000120'. " Your revenue or clearing GL account
          ls_glitem-profitcenter      = <fs_cal>-profit_center."lv_profitcenter.  "'"2001-COM'.
          ls_glitem-documentitemtext  = |{ ls_bill-uhid } - { ls_bill-pk_regid } - { ls_bill-patientname } | ."{ ls_bill-last_name } |.
          ls_glitem-assignmentreference = ls_bill-doctorname .
          ls_glitem-reference1idbybusinesspartner = ' '."ls_bill-billno.
          ls_glitem-reference2idbybusinesspartner = ls_bill-consumetype.
          ls_glitem-reference3idbybusinesspartner = ls_bill-formattedbillno.
          ls_glitem-material = ls_matnr.
          ls_glitem-quantity = <fs_cal>-quantity.
          ls_glitem-baseunit = 'EA'.
          ls_glitem-plant = ls_bill-plant.
          ls_glitem-taxcode = lv_tax_code. "'BB'.
          ls_glitem-taxitemacctgdocitemref = '001'.

          " Assign the amount to the GL line item
          CLEAR ls_amount.
          ls_amount-currencyrole = '00'.
          ls_amount-currency     = 'INR'.
          ls_amount-journalentryitemamount =  ( (  <fs_cal>-netamt * <fs_cal>-quantity ) - <fs_cal>-tax_amt ) * -1 . " <-- CRITICAL: Credit amount must be NEGATIVE.
          APPEND ls_amount TO ls_glitem-_currencyamount.
          APPEND ls_glitem TO ls_entry-%param-_glitems.

          IF ls_bill-igst IS INITIAL .

            lv_no += 1.
            CLEAR : ls_glitem .
            ls_glitem-glaccountlineitem =  lv_no.           "'000003'.
            ls_glitem-companycode       = ls_bill-company_code."'3000'.
            ls_glitem-glaccount = '20600010'.
            ls_glitem-taxcode = lv_tax_code. "'BB'.
            ls_glitem-taxitemacctgdocitemref = '001'.

            lv_total_amount = lv_total_amount +  ( (  <fs_cal>-netamt * <fs_cal>-quantity ) - <fs_cal>-tax_amt ).
*            lv_tax_val = <fs_cal>-tax_amt / 2  .
            lv_taxable = ( <fs_cal>-mrp * <fs_cal>-quantity ) - <fs_cal>-tax_amt.
            lv_tax_val = (  ( lv_taxable * <fs_cal>-tax_code ) / 100 ) / 2.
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
            ls_glitem-companycode       = ls_bill-company_code . " '3000'.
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
            ls_tax_amt-taxbaseamount = ( (  <fs_cal>-netamt * <fs_cal>-quantity ) - <fs_cal>-tax_amt )." '616.00'.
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
            ls_tax_amt-taxbaseamount = (  ( <fs_cal>-netamt * <fs_cal>-quantity ) - <fs_cal>-tax_amt )."'616.00'.
            ls_tax_amt-taxamount = lv_tax_val."'42.00'.
            APPEND ls_tax_amt TO ls_tax-_currencyamount.

            APPEND ls_tax TO ls_entry-%param-_taxitems.
          ENDIF.

        ENDLOOP.

        lv_no += 1.
        CLEAR : ls_glitem .
        ls_glitem-glaccountlineitem =  lv_no.               "'000003'.
        ls_glitem-companycode       = ls_bill-company_code."'3000'.
        ls_glitem-glaccount = '50000131'.
        ls_glitem-profitcenter = <fs_cal>-profit_center.

        lv_tax_sum = lv_tax_sum * 2 .
        lv_roundoff =  ( lv_total_amount  + lv_tax_sum ) .

        CLEAR ls_amount.
        ls_amount-currencyrole = '00'.
        ls_amount-currency     = 'INR'.
        ls_amount-journalentryitemamount = ( ls_bill-bill_netamount - lv_roundoff )   * -1 . " <-- CRITICAL: Credit amount must be NEGATIVE.
        APPEND ls_amount TO ls_glitem-_currencyamount.
        APPEND ls_glitem TO ls_entry-%param-_glitems.


        " Correctly assign the amount to the CUSTOMER line item itself
        CLEAR ls_amount.
        ls_amount-currencyrole = '00'. " Transaction Currency
        ls_amount-currency     = 'INR'.
        ls_amount-journalentryitemamount =  ls_bill-bill_netamount.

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
              DATA(lv_result) = ls_report-%msg->if_message~get_text( ).
              IF lv_error CS lv_result .
              ELSE.
                CONCATENATE lv_error lv_result INTO lv_error.
              ENDIF.
            ENDLOOP.
            UPDATE   zfi_phrmacy_bill
                    SET  messgae = @lv_error
                    WHERE fk_billid = @ls_bill-fk_billid.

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
                UPDATE zfi_phrmacy_bill
                   SET posted = @abap_true,
                   posting_no = @ls_je_mapped-accountingdocument
                 WHERE fk_billid = @ls_bill-fk_billid.
              ENDIF.
            ENDLOOP.
          ENDIF.
        ENDIF.
        CLEAR : lv_no,lt_entry,ls_post_failed,ls_post_mapped,ls_post_reported,lt_commit_failed,lt_commit_reported,ls_entry ,lv_taxable,lv_tax_code,lv_tax_sum,lv_tax_val,lv_total_amount.




        CASE ls_bill-consumetype+4(10).
          WHEN 'PHARMACY' OR 'Pharmacy'.
            DATA(l_storege) = 'PH01'.
          WHEN 'IOL'.
            l_storege = 'IOL1'.
        ENDCASE.

        """"""""""""""""""""""""""""""""""" Material Document Posting """""""""""""""""""""""""""""
        IF ls_je_mapped-accountingdocument IS NOT INITIAL.

          APPEND VALUE #(
        %cid              =  |CID_HEADER_{ 1 }|
        goodsmovementcode = '03'
        postingdate       = ls_bill-billdate
        documentdate      = ls_bill-billdate
        referencedocument     = 'R10'
        materialdocumentheadertext = ls_bill-formattedbillno

        " --- %control flags ---
        %control-goodsmovementcode = cl_abap_behv=>flag_changed
        %control-postingdate       = cl_abap_behv=>flag_changed
        %control-documentdate      = cl_abap_behv=>flag_changed
        %control-referencedocument = cl_abap_behv=>flag_changed
        %control-materialdocumentheadertext     = cl_abap_behv=>flag_changed
      )
       TO lt_header.

          LOOP AT lt_bill_items ASSIGNING FIELD-SYMBOL(<fs_mat_cal>)
               WHERE fk_billid = ls_bill-fk_billid.

            DATA(lv_material) = VALUE #( lt_product[ productoldid = <fs_mat_cal>-pk_itemid ]-product OPTIONAL ).
            APPEND VALUE #(
            %cid_ref = |CID_HEADER_{ 1 }|
              %target = VALUE #(
      (
        %cid     = |CID_ITM_{ sy-tabix }|
        plant    = ls_bill-plant
        material = lv_material
        goodsmovementtype   = '251'
        storagelocation     =  l_storege "'PH01'
        quantityinentryunit = <fs_mat_cal>-qty
        quantityinbaseunit = <fs_mat_cal>-qty
        entryunit           = 'EA'
        batch              = <fs_mat_cal>-batchno
        materialdocumentitemtext = <fs_mat_cal>-salestype
        shelflifeexpirationdate   = <fs_mat_cal>-expdate
        yy1_powgrn_mmi     = <fs_mat_cal>-iolpower
       yy1_modelgrn_mmi                      = <fs_mat_cal>-iolmodel
       yy1_mrp_mmi                           = <fs_mat_cal>-mrp

*        costcenter                  = <fs_mat_cal>-profit_center
        %control-plant               = cl_abap_behv=>flag_changed
        %control-material            = cl_abap_behv=>flag_changed
        %control-goodsmovementtype   = cl_abap_behv=>flag_changed
        %control-storagelocation     = cl_abap_behv=>flag_changed
        %control-quantityinentryunit = cl_abap_behv=>flag_changed
        %control-entryunit           = cl_abap_behv=>flag_changed
        %control-quantityinbaseunit = cl_abap_behv=>flag_changed
        %control-batch = cl_abap_behv=>flag_changed
        %control-yy1_powgrn_mmi  = cl_abap_behv=>flag_changed
        %control-yy1_modelgrn_mmi  = cl_abap_behv=>flag_changed
        %control-yy1_mrp_mmi        = cl_abap_behv=>flag_changed
        %control-materialdocumentitemtext = cl_abap_behv=>flag_changed
        %control-shelflifeexpirationdate        = cl_abap_behv=>flag_changed
        %control-costcenter = cl_abap_behv=>flag_changed
      )
    )
  ) TO lt_items_value.

            IF ls_bill-consumetype CS 'IOL'.

              APPEND VALUE #(
             %cid_ref = |CID_ITM_{ sy-tabix }|
             %target =  VALUE #(
                                 (  %cid = |CID_SERIAL_{ sy-tabix }|
                                    serialnumber = ls_bill-batchno
                                     %control-serialnumber                 = cl_abap_behv=>flag_changed
                                       ) )  )     TO lt_grn_sr.

            ENDIF.

          ENDLOOP.
*

          "---------------------------------------------------------------*
          " 3️⃣ Create Material Document header + items
          "---------------------------------------------------------------*
          MODIFY ENTITIES OF i_materialdocumenttp PRIVILEGED
          ENTITY materialdocument CREATE FROM lt_header
          ENTITY materialdocument CREATE BY \_materialdocumentitem FROM lt_items_value
          ENTITY materialdocumentitem CREATE BY \_serialnumber FROM lt_grn_sr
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
            DATA(lv_result1) = ls_report1-%msg->if_message~get_text( ).
            IF lv_error CS lv_result1.
            ELSE.
              CONCATENATE lv_error lv_result1 INTO lv_error.
            ENDIF.
          ENDLOOP.


          LOOP AT commit_reported-materialdocumentitem ASSIGNING FIELD-SYMBOL(<keys_item>).
            IF <keys_item>-materialdocumentyear IS NOT INITIAL.
              UPDATE zfi_phrmacy_bill
                 SET posting_year = @<keys_item>-materialdocumentyear,
                 material_doc = @<keys_item>-materialdocument
               WHERE fk_billid = @ls_bill-fk_billid.
            ELSE.
              UPDATE zfi_phrmacy_bill
              SET messgae = @lv_error
              WHERE fk_billid = @ls_bill-fk_billid.

            ENDIF.
          ENDLOOP.

          DATA(lv_doc) = <keys_item>-materialdocument.

          IF lv_doc IS INITIAL .
            ROLLBACK ENTITIES.
          ENDIF.

          CLEAR ls_create_mapped.
          CLEAR ls_create_failed.
          CLEAR ls_create_reported.
          CLEAR lt_header.
          CLEAR lt_items_value.
          CLEAR:commit_failed,commit_reported.

        ENDIF.

        CASE <fs_biils>-b2bstorename+4(10).
          WHEN 'Pharmacy' OR 'PHARMACY' OR 'OPD' OR 'OT'.
            DATA(l_order_type) = 'ZPHA'.
            DATA(l_storage_loc) = 'PH01'.
          WHEN 'IOL'.
            l_order_type = 'ZIOL'.
            l_storage_loc = 'IOL1'.
        ENDCASE.

        IF lv_doc IS NOT INITIAL .

          lv_po_date = |{ <fs_biils>-billdate(4) }-{ <fs_biils>-billdate+4(2) }-{ <fs_biils>-billdate+6(2) }|.


          ls_po_hdr-purchaseordertype       = l_order_type. "'ZPHA'.
          ls_po_hdr-companycode             = <fs_biils>-to_company.
          ls_po_hdr-purchasingorganization  = <fs_biils>-to_company.
          ls_po_hdr-purchasinggroup         = '001'.
          ls_po_hdr-supplier                = <fs_biils>-plant .
          ls_po_hdr-purchaseorderdate       =  lv_po_date. "'2025-12-01'.   "YYYYMMDD format for API
          ls_po_hdr-documentcurrency        = 'INR'.

          CLEAR lv_item.
          LOOP AT lt_bill_items ASSIGNING FIELD-SYMBOL(<f_itm>) WHERE fk_billid = <fs_biils>-fk_billid.
            lv_item +=  10 .
            CLEAR : lv_material.
            lv_material = VALUE #(  lt_product[ productoldid = <f_itm>-pk_itemid ]-product OPTIONAL ).
            " Item
            ls_po_item-purchaseorderitem         = lv_item .
            ls_po_item-material                  = lv_material.
            ls_po_item-plant                     = <f_itm>-to_plant.
            ls_po_item-orderquantity             = <f_itm>-qty.
            ls_po_item-netpriceamount            = <f_itm>-bill_netamount.
            ls_po_item-documentcurrency          = 'INR'.
            ls_po_item-purchaseorderquantityunit = 'EA'.
            ls_po_item-storagelocation           = l_storage_loc.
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
            CATCH cx_web_http_client_error.
              "handle exception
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
          IF   status-code = '201'.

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

            UPDATE zfi_phrmacy_bill
                  SET messgae = @lv_json_response
                WHERE fk_billid = @ls_bill-fk_billid.

          ENDIF.

        ENDIF.

        IF ls_resp-purchaseorder IS NOT INITIAL.

          APPEND VALUE #( %cid                       = |CID_HEADER_{ 1 }|
                                            goodsmovementcode          = '01'
                                            postingdate                =  ls_bill-billdate
                                            documentdate               =  ls_bill-billdate
                                            referencedocument          = 'R01'
                                            materialdocumentheadertext = <fs_biils>-formattedbillno

                                            " --- %control flags ---
                                            %control-goodsmovementcode = cl_abap_behv=>flag_changed
                                            %control-postingdate       = cl_abap_behv=>flag_changed
                                            %control-documentdate      = cl_abap_behv=>flag_changed
                                            %control-referencedocument = cl_abap_behv=>flag_changed )
                                   TO lt_grn_header.


          CLEAR lv_item .
          LOOP AT lt_bill_items ASSIGNING FIELD-SYMBOL(<l_bill_itm>) WHERE fk_billid = <fs_biils>-fk_billid.
            lv_item += 10.
            CLEAR lv_material.
            lv_material = VALUE #(  lt_product[ productoldid = <l_bill_itm>-pk_itemid ]-product OPTIONAL ).

            APPEND VALUE #( %cid_ref = |CID_HEADER_{ 1 }|
                            %target  = VALUE #( ( %cid                                  = |CID_ITM_{ sy-tabix }|
                                                  plant                                 = <l_bill_itm>-to_plant
                                                  goodsmovementtype                     = '101'
                                                  storagelocation                       = l_storage_loc
                                                  quantityinentryunit                   = <l_bill_itm>-qty
                                                  quantityinbaseunit                    = <l_bill_itm>-qty
                                                  entryunit                             = 'EA'
                                                  goodsmovementrefdoctype               = 'B'
                                                  purchaseorder                         = ls_resp-purchaseorder
                                                  purchaseorderitem                     = lv_item
                                                  yy1_powgrn_mmi                        = <l_bill_itm>-iolpower
                                                  yy1_modelgrn_mmi                      = <l_bill_itm>-iolmodel
                                                  yy1_mrp_mmi                           = <l_bill_itm>-mrp
                                                  shelflifeexpirationdate               = <l_bill_itm>-expdate
                                                  materialdocumentitemtext              = <l_bill_itm>-salestype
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
                                                  %control-shelflifeexpirationdate     = cl_abap_behv=>flag_changed
                                                  %control-materialdocumentitemtext    = cl_abap_behv=>flag_changed
                                                  ) ) )
                   TO lt_grn_itm.


            IF <l_bill_itm>-b2bstorename CS 'IOL'.
              CLEAR lt_grn_sr .
              APPEND VALUE #(
             %cid_ref = |CID_ITM_{ sy-tabix }|
             %target =  VALUE #(
                                 (  %cid = |CID_SERIAL_{ sy-tabix }|
                                    serialnumber = <l_bill_itm>-batchno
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
          CLEAR lv_grn_error.
          LOOP AT grn_commit_reported-materialdocumentitem INTO DATA(ls_grn_report).
            DATA(lv_grn_result) = ls_grn_report-%msg->if_message~get_text( ).
            IF lv_grn_error CS lv_grn_result .
            ELSE.
              CONCATENATE lv_grn_error lv_grn_result INTO lv_grn_error.
            ENDIF.
          ENDLOOP.

          LOOP AT grn_commit_reported-materialdocument ASSIGNING FIELD-SYMBOL(<grn_keys_item>).
            IF <grn_keys_item>-materialdocument IS NOT INITIAL.
              UPDATE zfi_phrmacy_bill
                  SET po_no = @ls_resp-purchaseorder,
                  material_doc_101 = @<grn_keys_item>-materialdocument
                WHERE fk_billid = @ls_bill-fk_billid.
            ELSE.
              UPDATE zfi_phrmacy_bill
                  SET messgae = @lv_grn_error
                WHERE fk_billid = @ls_bill-fk_billid.
            ENDIF.
          ENDLOOP.

          DATA(grn_doc) = <grn_keys_item>-materialdocument .

          IF grn_doc IS INITIAL .
            ROLLBACK ENTITIES .
          ENDIF.


        ENDIF.

        IF grn_doc IS NOT INITIAL.

          IF ls_bill-salestype = 'Consumption' OR ls_bill-salestype = 'BulkConsumption'.

            APPEND VALUE #(
        %cid              =  |CID_HEADER_{ 1 }|
        goodsmovementcode = '03'
        postingdate       = ls_bill-billdate
        documentdate      = ls_bill-billdate
        referencedocument     = 'R10'

        " --- %control flags ---
        %control-goodsmovementcode = cl_abap_behv=>flag_changed
        %control-postingdate       = cl_abap_behv=>flag_changed
        %control-documentdate      = cl_abap_behv=>flag_changed
        %control-referencedocument = cl_abap_behv=>flag_changed
      )
    TO lt_header.

            LOOP AT lt_bill_items ASSIGNING FIELD-SYMBOL(<fs_itm>)
                 WHERE fk_billid = ls_bill-fk_billid.

              DATA(ls_material) = VALUE #( lt_product[ productoldid = <fs_itm>-pk_itemid ]-product OPTIONAL ).
              APPEND VALUE #(
              %cid_ref = |CID_HEADER_{ 1 }|
      %target = VALUE #(
        (
          %cid     = |CID_ITM_{ sy-tabix }|
          plant    = <fs_itm>-to_plant
          material = ls_material
          goodsmovementtype   = '251'
          storagelocation     = l_storage_loc
          quantityinentryunit = <fs_itm>-qty
          quantityinbaseunit = <fs_itm>-qty
          entryunit           = 'EA'
          batch              = <fs_itm>-batchno
          materialdocumentitemtext  = <fs_itm>-salestype
           yy1_powgrn_mmi                        = <fs_itm>-iolpower
            yy1_modelgrn_mmi                      = <fs_itm>-iolmodel
            yy1_mrp_mmi                           = <fs_itm>-mrp
            shelflifeexpirationdate               = <fs_itm>-expdate
*        costcenter                  = <fs_mat_cal>-profit_center
          %control-plant               = cl_abap_behv=>flag_changed
          %control-material            = cl_abap_behv=>flag_changed
          %control-goodsmovementtype   = cl_abap_behv=>flag_changed
          %control-storagelocation     = cl_abap_behv=>flag_changed
          %control-quantityinentryunit = cl_abap_behv=>flag_changed
          %control-entryunit           = cl_abap_behv=>flag_changed
          %control-quantityinbaseunit = cl_abap_behv=>flag_changed
          %control-yy1_powgrn_mmi              = cl_abap_behv=>flag_changed
       %control-yy1_modelgrn_mmi            = cl_abap_behv=>flag_changed
         %control-yy1_mrp_mmi                 = cl_abap_behv=>flag_changed
          %control-batch = cl_abap_behv=>flag_changed
          %control-materialdocumentitemtext = cl_abap_behv=>flag_changed
          %control-costcenter = cl_abap_behv=>flag_changed
        )
      )
    ) TO lt_items_value.
            ENDLOOP.
*

            "---------------------------------------------------------------*
            " 3️⃣ Create Material Document header + items
            "---------------------------------------------------------------*
            MODIFY ENTITIES OF i_materialdocumenttp PRIVILEGED
            ENTITY materialdocument CREATE FROM lt_header
            ENTITY materialdocument CREATE BY \_materialdocumentitem FROM lt_items_value
            MAPPED   DATA(ls_create_mapped1)
            FAILED   DATA(ls_create_failed1)
            REPORTED DATA(ls_create_reported1).


            "---------------------------------------------------------------*
            " 4️⃣ Commit entities
            "---------------------------------------------------------------*
            COMMIT ENTITIES
              RESPONSE OF i_materialdocumenttp
              FAILED   DATA(commit_failed1)
              REPORTED DATA(commit_reported1).

            "---------------------------------------------------------------*
            " 5️⃣ Convert system-generated PIDs to final keys
            "---------------------------------------------------------------*
            CLEAR lv_error.
            LOOP AT commit_reported1-materialdocumentitem INTO DATA(ls_report11).
              DATA(lv_result11) = ls_report11-%msg->if_message~get_text( ).
              IF lv_error  CS lv_result11 .
              ELSE.
                CONCATENATE lv_error lv_result11 INTO lv_error.
              ENDIF.
            ENDLOOP.

            LOOP AT commit_reported1-materialdocumentitem ASSIGNING FIELD-SYMBOL(<keys_item1>).
              IF <keys_item1>-materialdocument IS NOT INITIAL.
                UPDATE zfi_phrmacy_bill
                   SET material_doc_bulk_con = @<keys_item1>-materialdocument
                 WHERE fk_billid = @ls_bill-fk_billid.
              ELSE.
                UPDATE zfi_phrmacy_bill
                SET messgae = @lv_error
                WHERE fk_billid = @ls_bill-fk_billid.
              ENDIF.
            ENDLOOP.

            CLEAR ls_create_mapped.
            CLEAR ls_create_failed.
            CLEAR ls_create_reported.
            CLEAR lt_header.
            CLEAR lt_items_value.
            CLEAR:commit_failed,commit_reported , lv_total_amount,lv_roundoff,lv_error.
          ENDIF.
        ENDIF.

        CLEAR: lv_doc,lv_po_date,ls_po_hdr,ls_po_item,lv_json_request,lv_json_response,
            status,ls_resp,lt_grn_header,lt_grn_itm,lt_grn_sr,ls_grn_create_mapped,
            ls_grn_create_failed,ls_grn_create_reported,grn_commit_failed,grn_commit_reported,
            lt_header,lt_items_value,ls_create_mapped1,ls_create_failed1,
            ls_create_reported1,commit_failed1,commit_reported1.
      ENDLOOP.
    ENDIF.


  ENDMETHOD.
ENDCLASS.
