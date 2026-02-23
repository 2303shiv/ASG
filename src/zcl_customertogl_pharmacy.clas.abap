CLASS zcl_customertogl_pharmacy DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .
  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS post_customer_to_gl.
ENDCLASS.



CLASS ZCL_CUSTOMERTOGL_PHARMACY IMPLEMENTATION.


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
             sale_type     TYPE zfi_phrmacy_bill-salestype,
           END OF ty_cal.

    TYPES: r_bdate  TYPE RANGE OF zfi_phrmacy_bill-billdate,
           r_billid TYPE RANGE OF zfi_phrmacy_bill-fk_billid.

    DATA: lt_cal TYPE TABLE OF ty_cal,
          ls_cal TYPE ty_cal.

    DATA : lt_items_value TYPE TABLE FOR CREATE i_materialdocumenttp\_materialdocumentitem,
           lt_header      TYPE TABLE FOR CREATE i_materialdocumenttp.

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


    "--------------------------------------------------------
    " 1. Read from your Z table (unposted customer bills)
    "--------------------------------------------------------

    SELECT * FROM zfi_phrmacy_bill
   WHERE  posted = @lv_posted
   AND billdate IN @lr_bdate
   AND fk_billid  IN  @lr_billid
   AND salesinvoicetype IN (  'B2C'  , 'SJ' )
   INTO TABLE @DATA(lt_bills) .
    IF sy-subrc =  0.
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
          ls_cal-sale_type = <fs_net>-salestype.
          COLLECT ls_cal INTO lt_cal.
          CLEAR ls_cal.
        ENDLOOP.
      ENDLOOP.

      SELECT product,productoldid FROM i_product  FOR ALL ENTRIES IN @lt_cal WHERE productoldid = @lt_cal-old_material INTO TABLE @DATA(lt_product).


      LOOP AT lt_bills INTO DATA(ls_bill).

        IF ls_bill-salesinvoicetype <> 'SJ'.
          CLEAR ls_entry.

          TRY.
              lv_cid = to_upper( cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ) ).
            CATCH cx_uuid_error.
              ASSERT 1 = 0.
          ENDTRY.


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
          IF  ls_bill-partyid = '1'.
            ls_aritem-customer          =  '0012000012'.
          ELSE.
            ls_aritem-customer          =  VALUE #( lt_tpa[  party_name = ls_bill-party_name ]-sap_cust_code OPTIONAL )..
          ENDIF.
          ls_aritem-businessplace     = ls_bill-business_place. "'MP02'.  " Often required for customer lines
          ls_aritem-documentitemtext  = ls_bill-doctorname.
          ls_aritem-businesssectioncode = ls_bill-section_code. "'1832'.
          ls_aritem-documentitemtext = | { ls_bill-uhid } - { ls_bill-pk_regid } - { ls_bill-patientname } |.
          ls_aritem-assignmentreference  = ls_bill-doctorname .
          ls_aritem-reference1idbybusinesspartner = ' '. "ls_bill-billno.
          ls_aritem-reference2idbybusinesspartner = ls_bill-consumetype.  "| { ls_bill-party_type  }/{ ls_bill-billing_head } |."dept_name.
          ls_aritem-reference3idbybusinesspartner = ls_bill-formattedbillno.
          ls_aritem-paymentreference = ls_bill-pk_regid .


          LOOP AT lt_cal  ASSIGNING FIELD-SYMBOL(<fs_cal>) WHERE bill_id = ls_bill-fk_billid.

            DATA(ls_matnr) = VALUE #(  lt_product[ productoldid = <fs_cal>-old_material ]-product OPTIONAL  ).

            lv_no = lv_no + 1.
            "-------------------------------
            " GL Line (Credit) - Item 2
            "-------------------------------
            CASE <fs_cal>-tax_code.
              WHEN '18.00'.
                lv_tax_code = 'BC'.
                lv_tax_rate = (  <fs_cal>-tax_code / 2 ) .
              WHEN '12.00'.
                lv_tax_code = 'BB'.
                lv_tax_rate = (  <fs_cal>-tax_code / 2 ) .
              WHEN '5.00'.
                lv_tax_code = 'I1'.
                lv_tax_rate = (  <fs_cal>-tax_code / 2 ) .
            ENDCASE.


            CLEAR ls_glitem.
            ls_glitem-glaccountlineitem = lv_no."'000002'. " <-- MUST BE DIFFERENT from the customer item number
            ls_glitem-companycode       = ls_bill-company_code.  "'2000'. " Company code is mandatory for GL lines
            ls_glitem-glaccount         = <fs_cal>-gl.
            ls_glitem-profitcenter      = <fs_cal>-profit_center.
            ls_glitem-documentitemtext  = |{ ls_bill-uhid } - { ls_bill-pk_regid } - { ls_bill-patientname } | .
            ls_glitem-assignmentreference = ls_bill-doctorname .
            ls_glitem-reference1idbybusinesspartner = ''."ls_bill-billno.
            ls_glitem-reference2idbybusinesspartner = ls_bill-consumetype.
            ls_glitem-reference3idbybusinesspartner = ls_bill-formattedbillno.
            ls_glitem-quantity = <fs_cal>-quantity.
            ls_glitem-material = ls_matnr.
            ls_glitem-plant = ls_bill-plant.
            ls_glitem-baseunit = 'EA'.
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
              ls_glitem-glaccountlineitem =  lv_no.
              ls_glitem-companycode       = ls_bill-company_code.
              ls_glitem-glaccount = '20600010'.
              ls_glitem-taxcode = lv_tax_code. "'BB'.
              ls_glitem-taxitemacctgdocitemref = '001'.
              ls_glitem-reference3idbybusinesspartner = ''.
              ls_glitem-assignmentreference = ''.


              lv_total_amount = lv_total_amount +  ( (  <fs_cal>-netamt * <fs_cal>-quantity ) - <fs_cal>-tax_amt ).

*            lv_tax_val = <fs_cal>-tax_amt / 2  .
              lv_taxable = ( <fs_cal>-mrp * <fs_cal>-quantity ) - <fs_cal>-tax_amt.
              lv_tax_val = (  ( lv_taxable * <fs_cal>-tax_code ) / 100 ) / 2.
              lv_tax_sum = lv_tax_sum + lv_tax_val .


              CLEAR ls_amount.
              ls_amount-currencyrole = '00'.
              ls_amount-currency     = 'INR'.
              ls_amount-journalentryitemamount = lv_tax_val * -1.  "'-42.00'. "'522.52-'."<fs_cal>"-netamt * -1. "ls_bill-netamt * -1. "'1000.00' * -1. " <-- CRITICAL: Credit amount must be NEGATIVE
              APPEND ls_amount TO ls_glitem-_currencyamount.
              APPEND ls_glitem TO ls_entry-%param-_glitems.

              lv_no += 1.
              CLEAR : ls_glitem .
              ls_glitem-glaccountlineitem = lv_no.          " '000004'.
              ls_glitem-companycode       = ls_bill-company_code . " '3000'.
              ls_glitem-glaccount = '20600011'.
              ls_glitem-taxcode = lv_tax_code ."'BB'.
              ls_glitem-taxitemacctgdocitemref = '001'.
              ls_glitem-reference3idbybusinesspartner = ''.
              ls_glitem-assignmentreference = ''.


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
          ls_glitem-glaccountlineitem =  lv_no.             "'000003'.
          ls_glitem-companycode       = ls_bill-company_code."'3000'.
          ls_glitem-glaccount = '50000131'.
          ls_glitem-profitcenter = <fs_cal>-profit_center.
          ls_glitem-assignmentreference = ' '.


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
          ls_amount-journalentryitemamount =  ls_bill-bill_netamount. " Debit Amount  ( lv_total_amount  + lv_tax_sum )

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
                IF lv_error CS lv_result.
                ELSE.
                  CONCATENATE lv_error lv_result INTO lv_error.
                ENDIF.
              ENDLOOP.
              UPDATE zfi_phrmacy_bill
                 SET messgae = @lv_error
               WHERE fk_billid = @ls_bill-fk_billid.
            ELSE.
              COMMIT ENTITIES BEGIN
              RESPONSE OF i_journalentrytp
              FAILED DATA(lt_commit_failed)
              REPORTED DATA(lt_commit_reported).
              ...
              COMMIT ENTITIES END.

*             " Mark bills as posted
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

          DATA(lv_acc_entry) = ls_je_mapped-accountingdocument .

          IF lv_acc_entry IS NOT INITIAL .
            """"""""""""""""""""""""""""""""""" Material Document Posting """""""""""""""""""""""""""""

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

            LOOP AT lt_cal ASSIGNING FIELD-SYMBOL(<fs_mat_cal>)
                 WHERE bill_id = ls_bill-fk_billid.

              DATA(ls_material) = VALUE #( lt_product[ productoldid = <fs_mat_cal>-old_material ]-product OPTIONAL ).
              APPEND VALUE #(
              %cid_ref = |CID_HEADER_{ 1 }|
      %target = VALUE #(
        (
          %cid     = |CID_ITM_{ sy-tabix }|
          plant    = ls_bill-plant
          material = ls_material
          goodsmovementtype   = '251'
          storagelocation     = 'PH01'
          quantityinentryunit = <fs_mat_cal>-quantity
          quantityinbaseunit = <fs_mat_cal>-quantity
          entryunit           = 'EA'
          batch              = <fs_mat_cal>-batch
          materialdocumentitemtext  = <fs_mat_cal>-sale_type
          costcenter                  = <fs_mat_cal>-profit_center
          %control-plant               = cl_abap_behv=>flag_changed
          %control-material            = cl_abap_behv=>flag_changed
          %control-goodsmovementtype   = cl_abap_behv=>flag_changed
          %control-storagelocation     = cl_abap_behv=>flag_changed
          %control-quantityinentryunit = cl_abap_behv=>flag_changed
          %control-entryunit           = cl_abap_behv=>flag_changed
          %control-quantityinbaseunit = cl_abap_behv=>flag_changed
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
            MODIFY ENTITIES OF i_materialdocumenttp
            ENTITY materialdocument CREATE FROM lt_header
            ENTITY materialdocument CREATE BY \_materialdocumentitem FROM lt_items_value
            MAPPED   DATA(ls_create_mapped)
            FAILED   DATA(ls_create_failed)
            REPORTED DATA(ls_create_reported).


            "---------------------------------------------------------------*
            " 4️⃣ Commit entities
            "---------------------------------------------------------------*
            COMMIT ENTITIES BEGIN
              RESPONSE OF i_materialdocumenttp
              FAILED   DATA(commit_failed)
              REPORTED DATA(commit_reported).
            ...
            COMMIT ENTITIES END.
            "---------------------------------------------------------------*
            " 5️⃣ Convert system-generated PIDs to final keys
            "---------------------------------------------------------------*
            CLEAR lv_error.
            LOOP AT commit_reported-materialdocumentitem INTO DATA(ls_report1).
              DATA(lv_result1) = ls_report1-%msg->if_message~get_text( ).
              IF lv_error CS lv_result1 .
              ELSE.
                CONCATENATE lv_error lv_result1 INTO lv_error.
              ENDIF.
            ENDLOOP.

            LOOP AT commit_reported-materialdocumentitem ASSIGNING FIELD-SYMBOL(<keys_item>).
              IF <keys_item>-materialdocument IS NOT INITIAL.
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

            DATA(lv_materialdoc) = <keys_item>-materialdocument .

            IF lv_materialdoc IS INITIAL.
              ROLLBACK ENTITIES.
            ENDIF.


          ENDIF.
**
**
        ELSE.
*-----------------------------------------------Bulk Consumption/Consumption ------------------------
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

          LOOP AT lt_cal ASSIGNING <fs_mat_cal>
               WHERE bill_id = ls_bill-fk_billid.

            ls_material = VALUE #( lt_product[ productoldid = <fs_mat_cal>-old_material ]-product OPTIONAL ).
            APPEND VALUE #(
            %cid_ref = |CID_HEADER_{ 1 }|
    %target = VALUE #(
      (
        %cid     = |CID_ITM_{ sy-tabix }|
        plant    = ls_bill-plant
        material = ls_material
        goodsmovementtype   = '201'
        storagelocation     = 'PH01'
        quantityinentryunit = <fs_mat_cal>-quantity
        quantityinbaseunit = <fs_mat_cal>-quantity
        entryunit           = 'EA'
        batch              = <fs_mat_cal>-batch
        materialdocumentitemtext = <fs_mat_cal>-sale_type
        costcenter                  = <fs_mat_cal>-profit_center
        yy1_mrp_mmi                 = <fs_mat_cal>-mrp
        %control-plant               = cl_abap_behv=>flag_changed
        %control-material            = cl_abap_behv=>flag_changed
        %control-goodsmovementtype   = cl_abap_behv=>flag_changed
        %control-storagelocation     = cl_abap_behv=>flag_changed
        %control-quantityinentryunit = cl_abap_behv=>flag_changed
        %control-entryunit           = cl_abap_behv=>flag_changed
        %control-quantityinbaseunit = cl_abap_behv=>flag_changed
        %control-batch = cl_abap_behv=>flag_changed
        %control-materialdocumentitemtext = cl_abap_behv=>flag_changed
        %control-costcenter = cl_abap_behv=>flag_changed
        %control-yy1_mrp_mmi  = cl_abap_behv=>flag_changed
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
          MAPPED   ls_create_mapped
          FAILED   ls_create_failed
          REPORTED ls_create_reported.


          "---------------------------------------------------------------*
          " 4️⃣ Commit entities
          "---------------------------------------------------------------*
          COMMIT ENTITIES
            RESPONSE OF i_materialdocumenttp
            FAILED   commit_failed
            REPORTED commit_reported.

          "---------------------------------------------------------------*
          " 5️⃣ Convert system-generated PIDs to final keys
          "---------------------------------------------------------------*
          CLEAR lv_error.
          LOOP AT commit_reported-materialdocumentitem INTO ls_report1.
            lv_result1 = ls_report1-%msg->if_message~get_text( ).
            IF lv_error CS lv_result1 .
            ELSE.
              CONCATENATE lv_error lv_result1 INTO lv_error.
            ENDIF.
          ENDLOOP.

          LOOP AT commit_reported-materialdocumentitem ASSIGNING <keys_item>.
            IF <keys_item>-materialdocument IS NOT INITIAL.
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

          lv_materialdoc = <keys_item>-materialdocument .

          IF lv_materialdoc IS INITIAL .
            ROLLBACK ENTITIES.
          ENDIF.

        ENDIF.
        CLEAR : lv_result  ,lv_result1.
        CLEAR : ls_post_failed,ls_post_mapped,lv_no,lt_entry,
                ls_post_reported,lt_commit_failed,lt_commit_reported,
                ls_entry ,lv_taxable,lv_tax_code,lv_tax_sum,lv_tax_val,lv_total_amount,lv_error,lv_cid,lv_roundoff,ls_je_mapped.

        CLEAR ls_create_mapped.
        CLEAR ls_create_failed.
        CLEAR ls_create_reported.
        CLEAR lt_header.
        CLEAR lt_items_value.
        CLEAR:commit_failed,commit_reported, lv_total_amount,lv_roundoff,lv_error..

      ENDLOOP.
    ENDIF.

  ENDMETHOD.
ENDCLASS.
