CLASS zcl_hospital_collection DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS post_customer_to_gl.
ENDCLASS.



CLASS zcl_hospital_collection IMPLEMENTATION.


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
           END OF ty_cal.

    TYPES: r_bdate  TYPE RANGE OF zfi_hstp_collect-paymentdate,
           r_deptyp TYPE RANGE OF zfi_hstp_collect-deposit_type,
           r_recid  TYPE RANGE OF zfi_hstp_collect-receipt_id.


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
          lv_no            TYPE numc5.

    DATA : lr_bdate TYPE r_bdate,
           lr_dep   TYPE r_deptyp,
           lr_recid TYPE r_recid.
    DATA: lv_posted TYPE char1.
    CONSTANTS:   lv_val     TYPE char6  VALUE '000001'.

    "--------------------------------------------------------
    " 1. Read from your Z table (unposted customer bills)
    "--------------------------------------------------------

    TRY.
        lv_cid = to_upper( cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ) ).
      CATCH cx_uuid_error.
        ASSERT 1 = 0.
    ENDTRY.

    SELECT * FROM zfi_hstp_collect
      WHERE paymentdate IN @lr_bdate
      AND  receipt_id IN @lr_recid
      AND deposit_type IN @lr_dep
      AND posted = @lv_posted
      INTO TABLE @DATA(lt_bills) ."UP TO 5 ROWS.
    IF sy-subrc =  0.
      SORT lt_bills BY receipt_id ASCENDING .
      DELETE ADJACENT DUPLICATES FROM lt_bills COMPARING receipt_id.

      SELECT SINGLE fiscalyear, fiscalperiod
        FROM i_fisccalendardateforcompcode
        WHERE calendardate = @sy-datum"@lv_date
        INTO (@lv_fiscal_year, @lv_fiscal_period).

      SELECT * FROM zfi_tpa_cus_map INTO TABLE @DATA(lt_tpa).


      LOOP AT lt_bills ASSIGNING FIELD-SYMBOL(<fs_biils>).
        SELECT * FROM zfi_hstp_collect WHERE receipt_id = @<fs_biils>-receipt_id INTO TABLE @DATA(lt_netram) .
        LOOP AT lt_netram ASSIGNING FIELD-SYMBOL(<fs_net>) .

          CASE <fs_net>-paytype.
            WHEN 'Cash'.
              ls_cal-gl = '0040140010'.
            WHEN 'Cards' OR 'CreditCard'.
              ls_cal-gl = '0040140020'.
            WHEN 'UPI' OR 'PAY TM'.
              ls_cal-gl = '0040140030'.
            WHEN 'Cheque'.
              ls_cal-gl = '0040140040'.
            WHEN 'NEFT'.
              ls_cal-gl = '0040140050'.
          ENDCASE.
*          ls_cal-gl = '50000050'.

          CONCATENATE <fs_net>-plant '-' 'COM' INTO DATA(lv_profitcenter).
*          CONCATENATE '3003' '-' 'PHY' INTO DATA(lv_profitcenter).

          ls_cal-profit_center = lv_profitcenter.
          ls_cal-bill_id  = <fs_net>-receipt_id.
          ls_cal-netamt = <fs_net>-amount_inr.
*          ls_cal-old_material = <fs_net>-pk_itemid.
*          ls_cal-tax_amt = <fs_net>-taxamount .
          COLLECT ls_cal INTO lt_cal.
          CLEAR ls_cal.
        ENDLOOP.

      ENDLOOP.

      LOOP AT lt_bills INTO DATA(ls_bill).

        CLEAR ls_entry.
        " ... your header data assignment remains the same ...
        ls_entry-%cid = lv_cid.
        ls_entry-%param-companycode             =  ls_bill-company_code. " '2000'.
        ls_entry-%param-businesstransactiontype = 'RFBU'.
        ls_entry-%param-accountingdocumenttype  = 'ZC'.
        ls_entry-%param-postingfiscalperiod     = lv_fiscal_period+1(2).
        ls_entry-%param-taxdeterminationdate = ls_bill-paymentdate.
        ls_entry-%param-documentdate            = ls_bill-paymentdate.
        ls_entry-%param-postingdate             = ls_bill-paymentdate.
        ls_entry-%param-createdbyuser           = sy-uname.


        "-------------------------------
        " Customer Line (Debit) - Item 1
        "-------------------------------
************* G/L Selection

************************************
        IF ls_bill-deposit_type <> 'Advance Deposit'.

          CLEAR ls_aritem.
          ls_aritem-glaccountlineitem =   lv_no = '000001'. " Unique item number
          ls_aritem-customer          = '0016000001'. " VALUE #( lt_tpa[  party_name = ls_bill-patient_name  ]-sap_cust_code OPTIONAL ). "'0012000012'. " Your customer number
          ls_aritem-businessplace     = ls_bill-business_place.
          ls_aritem-documentitemtext  = ls_bill-patient_name.
          ls_aritem-businesssectioncode = ls_bill-section_code. "'1832'.
          IF ls_bill-uhid IS NOT INITIAL.
            ls_aritem-documentitemtext = | { ls_bill-uhid } - { ls_bill-reg_id } - { ls_bill-patient_name } |.
          ELSE.
            ls_aritem-documentitemtext = | { ls_bill-reg_id } - { ls_bill-patient_name } |.
          ENDIF.
*        ls_aritem-assignmentreference  = ls_bill-doctor_name .
          ls_aritem-reference1idbybusinesspartner = ls_bill-collection_dept.
          ls_aritem-reference2idbybusinesspartner = ls_bill-billseries_name.
          ls_aritem-reference3idbybusinesspartner = ls_bill-receiptnumber.
          ls_aritem-paymentreference = ls_bill-reg_id.

*      " Correctly assign the amount to the CUSTOMER line item itself
          CLEAR ls_amount.
          ls_amount-currencyrole = '00'. " Transaction Currency
          ls_amount-currency     = 'INR'.
          ls_amount-journalentryitemamount = ls_bill-amount_inr * -1.
*
          APPEND ls_amount TO ls_aritem-_currencyamount.
*      " Append the completed customer line item to the header
          APPEND ls_aritem TO ls_entry-%param-_aritems.

        ELSE.
          CLEAR ls_glitem.
          ls_glitem-glaccountlineitem = lv_no = '000001'. " <-- MUST BE DIFFERENT from the customer item number
          ls_glitem-companycode       = ls_bill-company_code.  "'2000'. " Company code is mandatory for GL lines
          ls_glitem-glaccount         = '0020601020'." lv_gl."'0050000120'. " Your revenue or clearing GL account
          READ TABLE lt_cal ASSIGNING FIELD-SYMBOL(<fs_cal_tmp>) WITH KEY bill_id = ls_bill-receipt_id.
          IF sy-subrc = 0.
            ls_glitem-profitcenter = <fs_cal_tmp>-profit_center."lv_profitcenter.  "'"2001-COM'.
          ENDIF.

          IF ls_bill-uhid IS NOT INITIAL.
            ls_glitem-documentitemtext = | { ls_bill-uhid } - { ls_bill-reg_id } - { ls_bill-patient_name } |.
          ELSE.
            ls_glitem-documentitemtext = | { ls_bill-reg_id } - { ls_bill-patient_name } |.
          ENDIF.

* /         ls_glitem-assignmentreference = ls_bill-doctor_name .
          ls_glitem-reference1idbybusinesspartner = ls_bill-collection_dept.
          ls_glitem-reference2idbybusinesspartner = ls_bill-billseries_name.
          ls_glitem-reference3idbybusinesspartner = ls_bill-receiptnumber.


          " Assign the amount to the GL line item
          CLEAR ls_amount.
          ls_amount-currencyrole = '00'.
          ls_amount-currency     = 'INR'.
          ls_amount-journalentryitemamount = ls_bill-amount_inr * -1.  " <-- CRITICAL: Credit amount must be NEGATIVE
          APPEND ls_amount TO ls_glitem-_currencyamount.
          APPEND ls_glitem TO ls_entry-%param-_glitems.
        ENDIF.

        LOOP AT lt_cal  ASSIGNING FIELD-SYMBOL(<fs_cal>) WHERE bill_id = ls_bill-receipt_id.

          lv_no = lv_no + 1.
          "-------------------------------
          " GL Line (Credit) - Item 2
          "-------------------------------

          CLEAR ls_glitem.
          ls_glitem-glaccountlineitem = lv_no."'000002'. " <-- MUST BE DIFFERENT from the customer item number
          ls_glitem-companycode       = ls_bill-company_code.  "'2000'. " Company code is mandatory for GL lines
          ls_glitem-glaccount         = <fs_cal>-gl." lv_gl."'0050000120'. " Your revenue or clearing GL account
          ls_glitem-profitcenter      = <fs_cal>-profit_center.
          IF ls_bill-uhid IS NOT INITIAL.
            ls_glitem-documentitemtext = | { ls_bill-uhid } - { ls_bill-reg_id } - { ls_bill-patient_name } |.
          ELSE.
            ls_glitem-documentitemtext = | { ls_bill-reg_id } - { ls_bill-patient_name } |.
          ENDIF.

*          ls_glitem-assignmentreference = ls_bill-doctor_name .
          ls_glitem-reference1idbybusinesspartner = ls_bill-collection_dept.
          ls_glitem-reference2idbybusinesspartner = ls_bill-billseries_name.
          ls_glitem-reference3idbybusinesspartner = ls_bill-receiptnumber.


          " Assign the amount to the GL line item
          CLEAR ls_amount.
          ls_amount-currencyrole = '00'.
          ls_amount-currency     = 'INR'.
          ls_amount-journalentryitemamount = <fs_cal>-netamt. "ls_bill-netamt * -1. "'1000.00' * -1. " <-- CRITICAL: Credit amount must be NEGATIVE
          APPEND ls_amount TO ls_glitem-_currencyamount.
          APPEND ls_glitem TO ls_entry-%param-_glitems.

          " Append the completed GL line item to the header
        ENDLOOP.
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
            LOOP AT ls_post_reported-journalentry INTO DATA(ls_report).
              DATA(lv_result) = ls_report-%msg->if_message~get_text( ).
              IF lv_error CS lv_result .
              ELSE.
                CONCATENATE lv_error lv_result INTO lv_error.
              ENDIF.
              CLEAR lv_result.
            ENDLOOP.

            UPDATE zfi_hstp_collect
                   SET  messgae = @lv_error
                 WHERE receipt_id = @ls_bill-receipt_id.
          ELSE.
            COMMIT ENTITIES BEGIN
            RESPONSE OF i_journalentrytp
            FAILED DATA(lt_commit_failed)
            REPORTED DATA(lt_commit_reported).
            ...
            COMMIT ENTITIES END.

            DATA(ls_je_mapped) = VALUE #( lt_commit_reported-journalentry[ 1 ] OPTIONAL ).
            UPDATE zfi_hstp_collect
               SET posted = @abap_true,
               posting_doc = @ls_je_mapped-accountingdocument
             WHERE receipt_id = @ls_bill-receipt_id.

          ENDIF.

        ENDIF.
        CLEAR : lv_no.
        CLEAR: lt_entry,ls_post_failed,lt_commit_reported,ls_post_mapped,lt_commit_failed.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
