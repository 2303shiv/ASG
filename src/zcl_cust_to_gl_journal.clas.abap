CLASS zcl_cust_to_gl_journal DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.


    INTERFACES if_oo_adt_classrun.
    METHODS post_customer_to_gl
      IMPORTING
        iv_date TYPE sy-datum.

  PROTECTED SECTION.
  PRIVATE SECTION.
*METHODS post_customer_to_gl
*      IMPORTING
*        iv_date TYPE sy-datum.
    .
ENDCLASS.



CLASS ZCL_CUST_TO_GL_JOURNAL IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.

    DATA : lv_date TYPE sy-datum.
    lv_date = sy-datum - 1 .
    TRY.
        post_customer_to_gl(
        iv_date = lv_date
         ).
*        out->write( |Customer → GL posting finished successfully| ).
      CATCH cx_root INTO DATA(lx).
        out->write( |Error: { lx->get_text( ) }| ).
    ENDTRY.

  ENDMETHOD.


  METHOD post_customer_to_gl.

    TYPES: BEGIN OF ty_cal,
             bill_id          TYPE zfibill_netram-bill_id,
             customer         TYPE char10,
             gl               TYPE char10,
             profit_center    TYPE char30,
             netamt           TYPE zfibill_netram-netamt,
             dept_name        TYPE zfibill_netram-dept_name,
             insurance_amount TYPE zfibill_netram-bill_insuranceamount,
             patient_amount   TYPE zfibill_netram-bill_patientamount,
             party_name       TYPE zfibill_netram-party_name,
           END OF ty_cal.


    TYPES: r_bdate     TYPE RANGE OF zfibill_netram-bill_date,
           r_branchid  TYPE RANGE OF zfibill_netram-branch_id,
           r_partyname TYPE RANGE OF zfibill_netram-party_name,
           r_billid    TYPE RANGE OF zfibill_netram-bill_id.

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
          lv_total_amount  TYPE  p DECIMALS 2,
          lt_count         TYPE TABLE OF zfibill_netram,
          lv_roundoff      TYPE p DECIMALS 2,
          lv_no            TYPE numc5,
          lv_no_check      TYPE numc5.


    CONSTANTS: lv_val TYPE char6  VALUE '000001',
               lv_msg TYPE char100 VALUE 'Document created Sucessfully'.
    DATA: lv_posted TYPE char1.

    DATA : lr_bdate     TYPE r_bdate,
           lr_branchid  TYPE r_branchid,
           lr_partyname TYPE r_partyname,
           lr_billid    TYPE r_billid.
    "--------------------------------------------------------
    " 1. Read from your Z table (unposted customer bills)
    "--------------------------------------------------------
    lr_bdate = VALUE #( (   sign = 'I'
                         option = 'EQ'
                         low = iv_date ) )  .


    TRY.
        lv_cid = to_upper( cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ) ).
      CATCH cx_uuid_error.
        ASSERT 1 = 0.
    ENDTRY.

    SELECT * FROM zfibill_netram
      WHERE posted = @lv_posted
      AND bill_date IN @lr_bdate
      AND bill_id IN @lr_billid
      AND party_name IN @lr_partyname
      AND branch_id IN @lr_branchid
      AND netamt IS NOT INITIAL
      AND bill_netamount IS NOT INITIAL
      INTO TABLE @DATA(lt_bills) .
    IF sy-subrc =  0.
      SORT lt_bills BY bill_id ASCENDING .
      DELETE ADJACENT DUPLICATES FROM lt_bills COMPARING bill_id.

      SELECT SINGLE fiscalyear, fiscalperiod
        FROM i_fisccalendardateforcompcode
        WHERE calendardate = @sy-datum"@lv_date
        INTO (@lv_fiscal_year, @lv_fiscal_period).

      SELECT * FROM zfi_tpa_cus_map INTO TABLE @DATA(lt_tpa).


      LOOP AT lt_bills ASSIGNING FIELD-SYMBOL(<fs_biils>).
        SELECT * FROM zfibill_netram WHERE bill_id = @<fs_biils>-bill_id INTO TABLE @DATA(lt_netram) .
        LOOP AT lt_netram ASSIGNING FIELD-SYMBOL(<fs_net>) .

          IF <fs_net>-dept_name = 'Consultancy' OR <fs_net>-dept_name = 'Consultation' OR <fs_net>-dept_name = 'CONSULTATION'.
            DATA(lv_value) = 'CTN'.
          ELSEIF <fs_net>-dept_name = 'Lab' OR <fs_net>-dept_name = 'LAB'.
            lv_value = 'LAB'.
          ELSEIF <fs_net>-dept_name = 'Minor' OR  <fs_net>-dept_name = 'Investigation'.
            lv_value = 'MIN'.
          ELSEIF <fs_net>-dept_name = 'Other'.
            lv_value = 'OTH'.
          ELSEIF <fs_net>-dept_name = 'Surgery' .
            lv_value = 'RET'.
          ELSEIF  <fs_net>-dept_name = 'CATARACT' OR <fs_net>-dept_name = 'Cataract'.
            lv_value = 'CAT'.
          ELSEIF <fs_net>-dept_name = 'RETINA' OR <fs_net>-dept_name = 'Retina'.
            lv_value = 'RET'.
          ELSEIF <fs_net>-dept_name =   'Lasik' OR <fs_net>-dept_name = 'LASIK'.

*            IF <fs_net>-category_name = 'Cataract'.
*              lv_value = 'CAT'.
*            ELSEIF <fs_net>-category_name = 'Retina'.
*              lv_value = 'RET'.
*            ELSEIF <fs_net>-category_name = 'Lasik' .
*              lv_value = 'LSK'.
*            ENDIF.
          ENDIF.

          IF <fs_net>-billing_head = 'OPD BILLING' OR <fs_net>-billing_head = 'OP BILLING' .
            ls_cal-gl = '50000010'.
          ELSEIF <fs_net>-billing_head = 'IPD BILLING' OR <fs_net>-billing_head = 'IP BILLING'.
            ls_cal-gl = '50000020'.
          ELSEIF <fs_net>-billing_head = 'LAB'.
            ls_cal-gl = '50000030'.
          ENDIF.

          CONCATENATE <fs_net>-plant '-' lv_value INTO DATA(lv_profitcenter).

          ls_cal-profit_center = lv_profitcenter.
          ls_cal-bill_id  = <fs_net>-bill_id.
          ls_cal-netamt = <fs_net>-netamt.
          ls_cal-insurance_amount = <fs_net>-bill_patientamount.
          ls_cal-patient_amount = <fs_net>-bill_patientamount.
          ls_cal-party_name = <fs_net>-party_name.

          COLLECT ls_cal INTO lt_cal.
          CLEAR ls_cal.
        ENDLOOP.
      ENDLOOP.

      LOOP AT lt_bills INTO DATA(ls_bill).

        CLEAR ls_entry.
        " ... your header data assignment remains the same ...
        ls_entry-%cid = lv_cid.
        ls_entry-%param-companycode             = ls_bill-company_code. " '2000'.
        ls_entry-%param-businesstransactiontype = 'RFBU'.
        ls_entry-%param-accountingdocumenttype  = 'DR'.
        ls_entry-%param-postingfiscalperiod     = lv_fiscal_period+1(2).
        ls_entry-%param-taxdeterminationdate = ls_bill-bill_date.
        ls_entry-%param-documentdate            = ls_bill-bill_date.
        ls_entry-%param-postingdate             = ls_bill-bill_date.
        ls_entry-%param-accountingdocumentheadertext = 'B_Hospital'.
        ls_entry-%param-createdbyuser           = sy-uname.


        "-------------------------------
        " Customer Line (Debit) - Item 1
        "-------------------------------
        CLEAR ls_aritem.
        ls_aritem-glaccountlineitem =   lv_no = '000001'. " Unique item number
        ls_aritem-customer          = VALUE #( lt_tpa[  party_name = ls_bill-party_name  ]-sap_cust_code OPTIONAL ). "'0012000012'. " Your customer number
        ls_aritem-businessplace     = ls_bill-business_place. "'MP01'. " Often required for customer lines
        ls_aritem-businesssectioncode = ls_bill-section_code. "'1832'.
        IF ls_bill-uhid IS NOT INITIAL.
          ls_aritem-documentitemtext = |{ ls_bill-uhid } - { ls_bill-reg_id } - { ls_bill-first_name } { ls_bill-last_name } |.
        ELSE.
          ls_aritem-documentitemtext = |{ ls_bill-reg_id } - { ls_bill-first_name } { ls_bill-last_name } |.
        ENDIF.
        ls_aritem-assignmentreference  = ls_bill-doctor_name .
        ls_aritem-reference1idbybusinesspartner = ls_bill-service_name." ls_bill-bill_no.
        ls_aritem-reference2idbybusinesspartner = | { ls_bill-party_type  }/{ ls_bill-billing_head } |."dept_name.
        ls_aritem-reference3idbybusinesspartner = ls_bill-formattedbillno..
        ls_aritem-paymentreference = ls_bill-reg_id.


*      " Correctly assign the amount to the CUSTOMER line item itself
        CLEAR ls_amount.
        ls_amount-currencyrole = '00'. " Transaction Currency
        ls_amount-currency     = 'INR'.
        ls_amount-journalentryitemamount = ls_bill-bill_netamount." Debit Amount
*
        APPEND ls_amount TO ls_aritem-_currencyamount.
*      " Append the completed customer line item to the header
        APPEND ls_aritem TO ls_entry-%param-_aritems.

        LOOP AT lt_cal  ASSIGNING FIELD-SYMBOL(<fs_cal>) WHERE bill_id = ls_bill-bill_id.

          lv_no = lv_no + 1.
          "-------------------------------
          " GL Line (Credit) - Item 2
          "-------------------------------

          CLEAR ls_glitem.
          ls_glitem-glaccountlineitem = lv_no."'000002'. " <-- MUST BE DIFFERENT from the customer item number
          ls_glitem-companycode       = ls_bill-company_code.  "'2000'. " Company code is mandatory for GL lines
          ls_glitem-glaccount         = <fs_cal>-gl." lv_gl."'0050000120'. " Your revenue or clearing GL account
          ls_glitem-profitcenter      = <fs_cal>-profit_center."lv_profitcenter.  "'"2001-COM'.
          IF ls_bill-uhid IS NOT INITIAL.
            ls_glitem-documentitemtext  = |{ ls_bill-uhid } - { ls_bill-reg_id } - { ls_bill-first_name } { ls_bill-last_name } |.
          ELSE.
            ls_glitem-documentitemtext = |{ ls_bill-reg_id } - { ls_bill-first_name } { ls_bill-last_name } |.
          ENDIF.
          ls_glitem-assignmentreference = ls_bill-doctor_name ."
          ls_glitem-reference1idbybusinesspartner =   ls_bill-service_name.
          ls_glitem-reference2idbybusinesspartner = | { ls_bill-party_type  }/{ ls_bill-billing_head } |..
          ls_glitem-reference3idbybusinesspartner = ls_bill-formattedbillno.


          lv_roundoff = lv_roundoff + <fs_cal>-netamt .
          " Assign the amount to the GL line item

          CLEAR ls_amount.
          ls_amount-currencyrole = '00'.
          ls_amount-currency     = 'INR'.
          ls_amount-journalentryitemamount = <fs_cal>-netamt * -1. "ls_bill-netamt * -1. "'1000.00' * -1. " <-- CRITICAL: Credit amount must be NEGATIVE
          APPEND ls_amount TO ls_glitem-_currencyamount.
          APPEND ls_glitem TO ls_entry-%param-_glitems.

          " Append the completed GL line item to the header
        ENDLOOP.

        IF lv_roundoff < ls_bill-bill_netamount.

          lv_no += 1.
          CLEAR : ls_glitem .
          ls_glitem-glaccountlineitem =  lv_no.             "'000003'.
          ls_glitem-companycode       = ls_bill-company_code."'3000'.
          ls_glitem-glaccount = '50000131'.
          ls_glitem-profitcenter = <fs_cal>-profit_center.

          CLEAR ls_amount.
          ls_amount-currencyrole = '00'.
          ls_amount-currency     = 'INR'.
          ls_amount-journalentryitemamount = ( ls_bill-bill_netamount - lv_roundoff )   * -1 . " <-- CRITICAL: Credit amount must be NEGATIVE.
          APPEND ls_amount TO ls_glitem-_currencyamount.
          APPEND ls_glitem TO ls_entry-%param-_glitems.

        ENDIF.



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
              IF lv_error  CS lv_result .
              ELSE.
                CONCATENATE lv_error lv_result INTO lv_error.
              ENDIF.
            ENDLOOP.
            UPDATE zfibill_netram
                   SET  messgae = @lv_error
                 WHERE bill_id = @ls_bill-bill_id.
          ELSE.
            COMMIT ENTITIES BEGIN
            RESPONSE OF i_journalentrytp
            FAILED DATA(lt_commit_failed)
            REPORTED DATA(lt_commit_reported).
            COMMIT ENTITIES END.

            " Mark bills as posted
            DATA(ls_je_mapped) = VALUE #( lt_commit_reported-journalentry[ 1 ] OPTIONAL  ).
            UPDATE zfibill_netram
                SET posted = @abap_true,
                posting_doc = @ls_je_mapped-accountingdocument
              WHERE bill_id = @ls_bill-bill_id.
          ENDIF.
        ENDIF.
        CLEAR : lv_no, lt_entry,ls_post_mapped,ls_post_reported,ls_post_failed,lt_commit_reported,lt_commit_failed ,lv_error,lv_result.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
