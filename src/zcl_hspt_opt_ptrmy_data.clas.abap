CLASS zcl_hspt_opt_ptrmy_data DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
*    INTERFACES: if_rap_query_provider.
    INTERFACES if_oo_adt_classrun.
  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS zcl_hspt_opt_ptrmy_data IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.

    TYPES:BEGIN OF ty_payload,
            ref_type    TYPE char30,
            receipt_id  TYPE zfi_hstp_collect-receipt_id,
            reg_id      TYPE  zfi_hstp_collect-reg_id,
            posting_doc TYPE zfi_hstp_collect-posting_doc,
            paymentdate TYPE zfi_hstp_collect-paymentdate,
          END OF ty_payload.


    DATA:lt_payload TYPE STANDARD TABLE OF ty_payload,
         ls_payload TYPE ty_payload.

    DATA: lt_mapping TYPE /ui2/cl_json=>name_mappings.

    DATA:      lr_cscn TYPE if_com_scenario_factory=>ty_query-cscn_id_range.
    DATA:http_client  TYPE REF TO if_web_http_client,
         lo_response1 TYPE REF TO if_web_http_response.
    DATA:l_comm_scenario TYPE char30.
    DATA:l_service_id TYPE char40.
    DATA:str TYPE string,
         len TYPE i.
    DATA l_date TYPE sy-datum.
    l_date = sy-datum - 1.

    SELECT receipt_id,
           reg_id,
           collection_dept  ,
           posting_doc,
           paymentdate
           FROM zfi_hstp_collect WHERE posted EQ @abap_true AND paymentdate EQ @l_date  INTO TABLE @DATA(lt_collect) .

    SELECT bill_id , posting_doc FROM zfibill_netram WHERE posted EQ @abap_true AND bill_date EQ @l_date INTO TABLE @DATA(lt_bill).
    SELECT  fk_billid ,posting_no,material_doc,po_no,material_doc_101,material_doc_bulk_con  FROM zfi_phrmacy_bill  WHERE billdate EQ @l_date AND  posted EQ @abap_true INTO TABLE @DATA(lt_pharmacy).
    SELECT receipt_id, posting_doc ,collection_dept  FROM zfi_prmy_collect WHERE receiptdate EQ @l_date AND posted EQ @abap_true INTO TABLE @DATA(lt_phatmacy_collect) .
    SELECT fk_billid, bill_posting_no ,material_document_no  FROM zfi_opt_billing WHERE billdate EQ @l_date  AND posted EQ @abap_true INTO TABLE @DATA(lt_optical).
    SELECT advanced_id,collection_dept,posting_doc FROM zfi_opt_collect WHERE paymentdate EQ @l_date AND posted EQ @abap_true INTO TABLE @DATA(lt_opt_collect).

    lt_payload = VALUE #( BASE  lt_payload
      FOR <collect> IN lt_collect (
        ref_type    = <collect>-collection_dept
        posting_doc = <collect>-posting_doc
        receipt_id  = <collect>-receipt_id
      )
    ).
    lt_payload = VALUE #( BASE lt_payload
        FOR ls_bill IN lt_bill (
          ref_type = 'Hospital Billing'
          posting_doc = ls_bill-posting_doc
          receipt_id = ls_bill-bill_id      )     ).


    lt_payload = VALUE #( BASE lt_payload
           FOR ls_pharmacy IN lt_pharmacy (
             ref_type = 'Pharmacy Billing'
             posting_doc = |{ ls_pharmacy-posting_no }, { ls_pharmacy-material_doc }, { ls_pharmacy-po_no  } , { ls_pharmacy-material_doc_bulk_con } |
             receipt_id = ls_pharmacy-fk_billid )   ).

    lt_payload = VALUE #( BASE lt_payload
          FOR ls_phrmacy_collect IN lt_phatmacy_collect (
           ref_type = ls_phrmacy_collect-collection_dept
           posting_doc = ls_phrmacy_collect-posting_doc
           receipt_id = ls_phrmacy_collect-receipt_id  )   ).

    lt_payload = VALUE #( BASE lt_payload
           FOR ls_optical IN lt_optical
           (  ref_type = 'Optical Billing'
              posting_doc = | { ls_optical-bill_posting_no } , { ls_optical-material_document_no } |
              receipt_id = ls_optical-fk_billid )  ).

    lt_payload = VALUE #( BASE lt_payload
           FOR ls_opt_collect  IN lt_opt_collect
           ( ref_type = ls_opt_collect-collection_dept
           posting_doc = ls_opt_collect-posting_doc
           receipt_id = ls_opt_collect-advanced_id )  ).

*    lt_mapping = VALUE #( (  abap = 'REF_TYPE' json = 'RefType' )
*                           ( abap = 'POSTING_DOC' json = 'RefNo' )
*                           ( abap = 'RECEIPT_ID' json = 'PK_NetramTranId' ) ).



    TRY.

        CLEAR:len,str.

        DATA(lv_json) = /ui2/cl_json=>serialize( data = lt_payload
                                                compress    = abap_true
                                                pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).

        len = strlen( lv_json ).
        len = len - 1.
        lv_json = lv_json+1(len).
        lv_json = substring( val = lv_json off = 0 len = strlen( lv_json ) - 1 ).


        " find CA by scenario
        lr_cscn = VALUE #( ( sign = 'I' option = 'EQ' low = 'YY1_HSPTL_OPT_PHY_OBD_DOCUMENT' ) ).


        DATA(lo_factory) = cl_com_arrangement_factory=>create_instance( ).
        lo_factory->query_ca(
          EXPORTING
            is_query           = VALUE #( cscn_id_range = lr_cscn )
          IMPORTING
            et_com_arrangement = DATA(lt_ca) ).

        READ TABLE lt_ca INTO DATA(lo_ca) INDEX 1.

        l_comm_scenario = 'YY1_HSPTL_OPT_PHY_OBD_DOCUMENT'.
        l_service_id    = 'YY1_OUTBOUNDBILLINGDATA_REST'.


        DATA(lo_destination) = cl_http_destination_provider=>create_by_comm_arrangement(
                                                   comm_scenario  = l_comm_scenario
                                                   service_id     = l_service_id
                                                   comm_system_id = lo_ca->get_comm_system_id( )  ).


        DATA(lo_http_client) = cl_web_http_client_manager=>create_by_http_destination( i_destination = lo_destination ).

        " adding header fields
*          CONDENSE:ls_supplier-_gstin,ls_elogin_cred-id,ls_elogin_cred-password.
        lo_http_client->get_http_request( )->set_header_fields( VALUE #( ( name = if_web_http_header=>content_type value = if_web_http_header=>accept_application_json )
                                                                         ( name = if_web_http_header=>accept       value = if_web_http_header=>accept_application_json )
*                                                                           ( name = 'username'                       value = ls_elogin_cred-id  ) "User Name
*                                                                           ( name = 'password'                       value = ls_elogin_cred-password ) "Password
*                                                                           ( name = 'ip_address'                     value = lv_ipaddress ) "IP Address

                                                                          ) ).

        DATA(lo_request) = lo_http_client->get_http_request( ).

        lo_request->set_text(
          EXPORTING
            i_text   =  lv_json
*            i_offset = 0
*            i_length = -1
          RECEIVING
           r_value  = DATA(lv_ret_val)  ).
*        CATCH cx_web_message_error.
        lo_response1 = lo_http_client->execute( if_web_http_client=>post ).

        DATA(status) = lo_response1->get_status( ).
        IF status-code NE 200.
*            APPEND VALUE #( %tky = ls_acct-accountingdocument
*                            %msg = new_message( id = 'ZEINV_MSG'
*                            number = '029'
*                            severity = if_abap_behv_message=>severity-error )
*                            %element-document_no = if_abap_behv=>mk-on ) TO reported-zr_fi_einvoice_det.
          EXIT.
        ENDIF.
        DATA(lv_xml_results) = lo_response1->get_text( ).

      CATCH cx_root INTO DATA(lx_exception).

    ENDTRY.





  ENDMETHOD.
ENDCLASS.
