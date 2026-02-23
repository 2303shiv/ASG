CLASS zcl__tax_inv_stock_transfer DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    METHODS stock_transfer.
ENDCLASS.



CLASS ZCL__TAX_INV_STOCK_TRANSFER IMPLEMENTATION.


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

    DATA: lv_count TYPE numc5.
    DATA lv_po_date TYPE string.
    DATA lv_url TYPE string.
    " ----------------------------------------------------------------Tax Invoice --------------------------------------------------

    SELECT * FROM zfi_stock_trsfr
      WHERE pk_issueid IN @lr_billid
      AND  issue_date  IN @lr_bdate
        AND trantype   IN ( 'Tax Invoice'  )
      INTO TABLE @DATA(lt_invoice_stock).

    IF sy-subrc = 0.
      SELECT product,productoldid FROM i_product
        FOR ALL ENTRIES IN @lt_invoice_stock
        WHERE productoldid = @lt_invoice_stock-pk_itemid
        INTO TABLE @DATA(lt_product).

      DATA(l_invoice_item) = lt_invoice_stock.
      SORT lt_invoice_stock ASCENDING BY pk_issueid.
      DELETE ADJACENT DUPLICATES FROM lt_invoice_stock COMPARING pk_issueid.

      LOOP AT lt_invoice_stock ASSIGNING FIELD-SYMBOL(<fs_inv_stock>).


        APPEND VALUE #( %cid                       = |CID_HEADER_{ 1 }|
                        goodsmovementcode          = '03'
                        postingdate                =  <fs_inv_stock>-issue_date"sy-datum "'20251003' " ls_bill-billdate
                        documentdate               =  <fs_inv_stock>-issue_date "sy-datum "'20251003' " ls_bill-billdate
                        referencedocument          = 'R10'
                        materialdocumentheadertext = <fs_inv_stock>-formattedissueno

                        " --- %control flags ---
                        %control-goodsmovementcode = cl_abap_behv=>flag_changed
                        %control-postingdate       = cl_abap_behv=>flag_changed
                        %control-documentdate      = cl_abap_behv=>flag_changed
                        %control-referencedocument = cl_abap_behv=>flag_changed )
               TO lt_header.

        LOOP AT l_invoice_item ASSIGNING FIELD-SYMBOL(<fs_inv_item>) WHERE pk_issueid = <fs_inv_stock>-pk_issueid.
*          CLEAR lv_material.
          DATA(lv_material) = VALUE #(  lt_product[ productoldid = <fs_inv_item>-pk_itemid ]-product OPTIONAL ).

          APPEND VALUE #( %cid_ref = |CID_HEADER_{ 1 }|
                          %target  = VALUE #( ( %cid                                  = |CID_ITM_{ sy-tabix }|
                                                plant                                 = <fs_inv_item>-fromplant
                                                material                              = lv_material
                                                goodsmovementtype                     = '251'
                                                storagelocation                       = 'MN01' "'OPDC'"<fs_inv_item>-fromstorageloc
                                                quantityinentryunit                   = <fs_inv_item>-issuedqty
                                                quantityinbaseunit                    = <fs_inv_item>-issuedqty
                                                entryunit                             = 'EA'
                                                batch                                 = <fs_inv_item>-batchno
*                                                CostCenter                            = <fs_mat_cal>-profit_center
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


          IF <fs_inv_item>-issuetodepartment CS 'IOL'.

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
            UPDATE zfi_stock_trsfr
               SET material_doc = @<keys_item>-materialdocument
             WHERE pk_issueid = @<fs_inv_stock>-pk_issueid.
          ELSE.
            UPDATE zfi_stock_trsfr
            SET message = @lv_error
          WHERE pk_issueid = @<fs_inv_stock>-pk_issueid.
          ENDIF.
        ENDLOOP.

        DATA(lv_material_doc) = <keys_item>-materialdocument.

        IF lv_material_doc IS INITIAL.
          ROLLBACK ENTITIES.
        ENDIF.


        CASE <fs_inv_stock>-issuetodepartment+4(10).
          WHEN 'Pharmacy' OR 'PHARMACY' OR 'OPD' OR 'OT'.
            DATA(l_order_type) = 'ZPHA'.
          WHEN 'IOL'.
            l_order_type = 'ZIOL'.
        ENDCASE.

*--------------------------------------------------PurchaSE ORDER ------------------------------------------------
        IF lv_material_doc IS NOT INITIAL.
          lv_po_date = |{ <fs_inv_stock>-issue_date(4) }-{ <fs_inv_stock>-issue_date+4(2) }-{ <fs_inv_stock>-issue_date+6(2) }|.


          ls_po_hdr-purchaseordertype       = l_order_type . "'ZPHA'.
          ls_po_hdr-companycode             = <fs_inv_stock>-tocompanycode.
          ls_po_hdr-purchasingorganization  = <fs_inv_stock>-tocompanycode.
          ls_po_hdr-purchasinggroup         = '001'.
          ls_po_hdr-supplier                = <fs_inv_stock>-fromplant .
          ls_po_hdr-purchaseorderdate       =   lv_po_date. "YYYYMMDD format for API
          ls_po_hdr-documentcurrency        = 'INR'.

          LOOP AT l_invoice_item ASSIGNING FIELD-SYMBOL(<f_itm>) WHERE pk_issueid = <fs_inv_stock>-pk_issueid.
            lv_count = lv_count + 10 .
            CLEAR : lv_material.
            lv_material = VALUE #(  lt_product[ productoldid = <f_itm>-pk_itemid ]-product OPTIONAL ).
            " Item
            ls_po_item-purchaseorderitem         = lv_count .
            ls_po_item-material                  = lv_material.
            ls_po_item-plant                     = <f_itm>-toplant.
            ls_po_item-orderquantity             = <f_itm>-issuedqty.
            ls_po_item-netpriceamount            = <f_itm>-netvalue.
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

          ELSEIF  sy-sysid = 'B48'. .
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

          TRY .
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

            UPDATE zfi_stock_trsfr
                 SET  message = @lv_json_response
               WHERE pk_issueid = @<fs_inv_stock>-pk_issueid.
          ENDIF.
          " ------------------------------------------------------------------- GRN -----------------------------------------------------
          IF ls_resp-purchaseorder IS NOT INITIAL.


            APPEND VALUE #( %cid                       = |CID_HEADER_{ 1 }|
                                     goodsmovementcode          = '01'
                                     postingdate                = <fs_inv_stock>-issue_date"sy-datum "'20251003' " ls_bill-billdate
                                     documentdate               = <fs_inv_stock>-issue_date "sy-datum "'20251003' " ls_bill-billdate
                                     referencedocument          = 'R01'
                                     materialdocumentheadertext = <fs_inv_stock>-formattedissueno

                                     " --- %control flags ---
                                     %control-goodsmovementcode = cl_abap_behv=>flag_changed
                                     %control-postingdate       = cl_abap_behv=>flag_changed
                                     %control-documentdate      = cl_abap_behv=>flag_changed
                                     %control-referencedocument = cl_abap_behv=>flag_changed )
                            TO lt_grn_header.


            CLEAR lv_count .
            LOOP AT l_invoice_item ASSIGNING FIELD-SYMBOL(<fs_grn_inv_item>) WHERE pk_issueid = <fs_inv_stock>-pk_issueid.
              lv_count += 10.
              CLEAR lv_material.
              lv_material = VALUE #(  lt_product[ productoldid = <fs_grn_inv_item>-pk_itemid ]-product OPTIONAL ).

              APPEND VALUE #( %cid_ref = |CID_HEADER_{ 1 }|
                              %target  = VALUE #( ( %cid                                  = |CID_ITM_{ sy-tabix }|
                                                    plant                                 = <fs_grn_inv_item>-toplant
*                                                  material                              = lv_material
                                                    goodsmovementtype                     = '101'
                                                    storagelocation                       = <fs_grn_inv_item>-tostorageloc
                                                    quantityinentryunit                   = <fs_grn_inv_item>-issuedqty
                                                    quantityinbaseunit                    = <fs_grn_inv_item>-issuedqty
                                                    entryunit                             = 'EA'
                                                    goodsmovementrefdoctype               = 'B'
                                                    purchaseorder                         = ls_resp-purchaseorder
                                                    purchaseorderitem                     = lv_count

                                                    yy1_powgrn_mmi                        = <fs_grn_inv_item>-iolpower
                                                    yy1_modelgrn_mmi                      = <fs_grn_inv_item>-iolmodel
                                                    yy1_mrp_mmi                           = <fs_grn_inv_item>-mrp
                                                    %control-plant                        = cl_abap_behv=>flag_changed
                                                    %control-material                     = cl_abap_behv=>flag_changed
                                                    %control-goodsmovementtype            = cl_abap_behv=>flag_changed
                                                    %control-storagelocation              = cl_abap_behv=>flag_changed
                                                    %control-quantityinentryunit          = cl_abap_behv=>flag_changed
                                                    %control-quantityinbaseunit           = cl_abap_behv=>flag_changed
                                                    %control-goodsmovementrefdoctype      = cl_abap_behv=>flag_changed
                                                    %control-purchaseorder               = cl_abap_behv=>flag_changed
                                                    %control-purchaseorderitem           = cl_abap_behv=>flag_changed
                                                    %control-yy1_powgrn_mmi   = cl_abap_behv=>flag_changed
                                                    %control-yy1_modelgrn_mmi  = cl_abap_behv=>flag_changed
                                                    %control-yy1_mrp_mmi      = cl_abap_behv=>flag_changed

                                                    ) ) )
                     TO lt_grn_itm.


              IF <fs_grn_inv_item>-issuetodepartment CS 'IOL'.
                CLEAR lt_grn_sr.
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
                   ENTITY materialdocument CREATE FROM lt_grn_header
                   ENTITY materialdocument CREATE BY \_materialdocumentitem FROM lt_grn_itm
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

            LOOP AT grn_commit_reported-materialdocumentitem ASSIGNING FIELD-SYMBOL(<grn_keys_item>).
              IF <grn_keys_item>-materialdocument IS NOT INITIAL.
                UPDATE zfi_stock_trsfr
                   SET grn_doc = @<grn_keys_item>-materialdocument,
                       po_no = @ls_resp-purchaseorder
                 WHERE pk_issueid = @<fs_inv_stock>-pk_issueid.
              ELSE.
                UPDATE zfi_stock_trsfr
                SET message = @lv_grn_error
              WHERE pk_issueid = @<fs_inv_stock>-pk_issueid.
              ENDIF.
            ENDLOOP.


          ENDIF.
        ENDIF.
        CLEAR : lt_header,lt_items_value,lt_grn_sr,ls_create_mapped,ls_create_failed,
                ls_create_reported,commit_failed,commit_reported,ls_po_hdr,ls_po_item,
                lv_json_request,lv_json_response,status,lt_grn_header,lt_grn_itm,
                lt_grn_sr,ls_grn_create_mapped,ls_grn_create_failed,ls_grn_create_reported,
                grn_commit_failed,grn_commit_reported.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
