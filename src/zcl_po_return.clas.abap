CLASS zcl_po_return DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS po_return.
ENDCLASS.



CLASS ZCL_PO_RETURN IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
    TRY.
        po_return( ).
      CATCH cx_root INTO DATA(lx).
        out->write( |Error: { lx->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD po_return.


    DATA lt_items_value TYPE TABLE FOR CREATE i_materialdocumenttp\_materialdocumentitem.
    DATA lt_header      TYPE TABLE FOR CREATE i_materialdocumenttp.
    DATA lt_pohdr       TYPE TABLE FOR CREATE i_purchaseordertp_2.
    DATA lt_poitem      TYPE TABLE FOR CREATE i_purchaseordertp_2\_purchaseorderitem.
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
             isreturnsitem             TYPE abap_bool,  "char4, "boole_d_gfn,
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

    TYPES: r_bdate TYPE RANGE OF zpo_returen-returndate,
           r_po_id TYPE RANGE OF zpo_returen-pk_purchasereturnid.

    DATA: ls_po_hdr  TYPE ty_po_hdr,
          lt_po_item TYPE STANDARD TABLE OF ty_po_item,
          ls_po_item TYPE ty_po_item,
          ls_resp    TYPE ty_po_resp.


    DATA: lt_mapping TYPE /ui2/cl_json=>name_mappings.

    DATA: lv_item TYPE numc5.
    DATA: lv_grn_error TYPE string,
          lv_po_date   TYPE string..
    DATA : lr_bdate TYPE r_bdate,
           lr_po    TYPE r_po_id.



*--------------------------------------------------------------------------------------------------------------------------------------------

    SELECT * FROM zpo_returen
   WHERE pk_purchasereturnid IN @lr_po
    AND returndate IN @lr_bdate
   INTO TABLE @DATA(lt_return).

    IF sy-subrc = 0.
      SELECT product,productoldid FROM i_product
          FOR ALL ENTRIES IN @lt_return
          WHERE productoldid = @lt_return-item_id
          INTO TABLE @DATA(lt_product).

      SELECT businesspartner,businesspartneridbyextsystem FROM i_businesspartner
      FOR ALL ENTRIES IN @lt_return
      WHERE businesspartneridbyextsystem = @lt_return-supplierid INTO TABLE @DATA(lt_partner).


      DATA(l_item) = lt_return.
      SORT lt_return   ASCENDING BY pk_purchasereturnid.
      DELETE ADJACENT DUPLICATES FROM lt_return COMPARING pk_purchasereturnid.



      LOOP AT lt_return ASSIGNING FIELD-SYMBOL(<fs_return>).

        lv_po_date = |{ <fs_return>-returndate(4) }-{ <fs_return>-returndate+4(2) }-{ <fs_return>-returndate+6(2) }|.
        DATA(lv_supplier) = VALUE #( lt_partner[ businesspartneridbyextsystem = <fs_return>-supplierid ]-businesspartner OPTIONAL    ).

        ls_po_hdr-purchaseordertype       =  'ZRET'. "l_order_type. "'ZPHA'.
        ls_po_hdr-companycode             = <fs_return>-companycode.
        ls_po_hdr-purchasingorganization  = <fs_return>-companycode..
        ls_po_hdr-purchasinggroup         = '001'.
        ls_po_hdr-supplier                = lv_supplier. "'0001300418'.
        ls_po_hdr-purchaseorderdate       =  lv_po_date. "'2025-12-09'.   "YYYYMMDD format for API
        ls_po_hdr-documentcurrency        = 'INR'.

        CLEAR lv_item.
        LOOP AT l_item ASSIGNING FIELD-SYMBOL(<f_itm>) WHERE pk_purchasereturnid = <fs_return>-pk_purchasereturnid.
          lv_item +=  10 .

          DATA(lv_material) = VALUE #(  lt_product[ productoldid = <f_itm>-item_id ]-product OPTIONAL ).
          " Item
          ls_po_item-purchaseorderitem         = lv_item .
          ls_po_item-material                  = lv_material.
          ls_po_item-plant                     = <f_itm>-plant.
          ls_po_item-orderquantity             = <f_itm>-returnqty.
          ls_po_item-netpriceamount            = <f_itm>-net_value.
          ls_po_item-documentcurrency          = 'INR'.
          ls_po_item-purchaseorderquantityunit = 'EA'.
          ls_po_item-storagelocation           =  'MN01'.
          ls_po_item-batch                     = <f_itm>-batchno .
          ls_po_item-accountassignmentcategory = ''.
          ls_po_item-isreturnsitem                  = abap_true. "'true'.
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
                               ( abap = 'ISRETURNSITEM' json = 'IsReturnsItem' )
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
          CATCH cx_web_http_client_error .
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

        IF status-code = '201'.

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

          UPDATE zpo_returen
               SET message = @ls_resp-error
             WHERE pk_purchasereturnid = @<fs_return>-pk_purchasereturnid.


        ENDIF.
        " ------------------------------------------------------------------- GRN -----------------------------------------------------
        IF ls_resp-purchaseorder IS NOT INITIAL.

          APPEND VALUE #( %cid                       = |CID_HEADER_{ 1 }|
                                   goodsmovementcode          = '01'
                                   postingdate                = sy-datum "'20251003' " ls_bill-billdate
                                   documentdate               = sy-datum "'20251003' " ls_bill-billdate
                                   referencedocument          = 'R01'
*                                   materialdocumentheadertext =

                                   " --- %control flags ---
                                   %control-goodsmovementcode = cl_abap_behv=>flag_changed
                                   %control-postingdate       = cl_abap_behv=>flag_changed
                                   %control-documentdate      = cl_abap_behv=>flag_changed
                                   %control-referencedocument = cl_abap_behv=>flag_changed )
                          TO lt_grn_header.


          CLEAR lv_item .
          LOOP AT l_item ASSIGNING FIELD-SYMBOL(<f_grn_item>) WHERE pk_purchasereturnid = <fs_return>-pk_purchasereturnid.
            lv_item += 10.
*            CLEAR lv_material.
*            lv_material = VALUE #(  lt_product[ productoldid = <f_grn_item>-item_id ]-product OPTIONAL ).

            APPEND VALUE #( %cid_ref = |CID_HEADER_{ 1 }|
                            %target  = VALUE #( ( %cid                                  = |CID_ITM_{ sy-tabix }|
                                                  plant                                 = <f_grn_item>-plant
                                                  goodsmovementtype                     = '101'
*                                                  storagelocation                       = 'PH01'
                                                  quantityinentryunit                   = <f_grn_item>-returnqty
                                                  quantityinbaseunit                    = <f_grn_item>-returnqty
                                                  entryunit                             = 'EA'
                                                  goodsmovementrefdoctype               = 'B'
                                                  purchaseorder                         = ls_resp-purchaseorder
                                                  purchaseorderitem                     = lv_item
                                                  yy1_powgrn_mmi                        = <f_grn_item>-iolpower
                                                  yy1_modelgrn_mmi                      = <f_grn_item>-iolmodel
*                                                  yy1_mrp_mmi                           = <f_grn_item>-
                                                  %control-plant                        = cl_abap_behv=>flag_changed
                                                  %control-goodsmovementtype            = cl_abap_behv=>flag_changed
*                                                  %control-storagelocation              = cl_abap_behv=>flag_changed
                                                  %control-quantityinentryunit          = cl_abap_behv=>flag_changed
                                                  %control-quantityinbaseunit           = cl_abap_behv=>flag_changed
                                                  %control-goodsmovementrefdoctype      = cl_abap_behv=>flag_changed
                                                  %control-entryunit                    = cl_abap_behv=>flag_changed
                                                  %control-purchaseorder               = cl_abap_behv=>flag_changed
                                                  %control-purchaseorderitem           = cl_abap_behv=>flag_changed
                                                  %control-yy1_powgrn_mmi              = cl_abap_behv=>flag_changed
                                                  %control-yy1_modelgrn_mmi            = cl_abap_behv=>flag_changed
*                                                  %control-yy1_mrp_mmi                 = cl_abap_behv=>flag_changed
                                                  ) ) )
                   TO lt_grn_itm.


            IF <f_grn_item>-itemgroup CS 'IOL'.

              APPEND VALUE #(
             %cid_ref = |CID_ITM_{ sy-tabix }|
             %target =  VALUE #(
                                 (  %cid = |CID_SERIAL_{ sy-tabix }|
                                    serialnumber = <f_grn_item>-batchno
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
              UPDATE zpo_returen
                 SET sap_po_no = @ls_resp-purchaseorder,
                     material_doc = @<grn_keys_item>-materialdocument,
                     material_doc_year = @<grn_keys_item>-materialdocumentyear
               WHERE pk_purchasereturnid = @<fs_return>-pk_purchasereturnid.
            ELSE.
              UPDATE zpo_returen
              SET message = @lv_grn_error
            WHERE pk_purchasereturnid = @<fs_return>-pk_purchasereturnid.
            ENDIF.
          ENDLOOP.


        ENDIF.

        CLEAR : ls_po_hdr,lv_json_response,lv_json_request,lt_grn_header,lt_grn_itm,lt_grn_sr,
        ls_grn_create_mapped,ls_grn_create_failed,ls_grn_create_reported,grn_commit_failed,
        grn_commit_reported,status,lt_grn_sr ..

      ENDLOOP.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
