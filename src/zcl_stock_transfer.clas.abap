CLASS zcl_stock_transfer DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    METHODS stock_transfer.
ENDCLASS.



CLASS ZCL_STOCK_TRANSFER IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
    TRY.
        stock_transfer( ).
      CATCH cx_root INTO DATA(lx).
        out->write( |Error: { lx->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD stock_transfer.

    TYPES: r_bdate   TYPE RANGE OF zfi_stock_trsfr-issue_date,
           r_issueid TYPE RANGE OF zfi_stock_trsfr-pk_issueid.

    DATA lt_items_value TYPE TABLE FOR CREATE i_materialdocumenttp\_materialdocumentitem.
    DATA lt_header      TYPE TABLE FOR CREATE i_materialdocumenttp.
    DATA lt_pohdr       TYPE TABLE FOR CREATE i_purchaseordertp_2.
    DATA lt_poitem      TYPE TABLE FOR CREATE i_purchaseordertp_2\_purchaseorderitem.
    DATA: lt_grn_header TYPE TABLE FOR CREATE i_materialdocumenttp,
          lt_grn_itm    TYPE TABLE FOR CREATE i_materialdocumenttp\_materialdocumentitem.
    DATA : lt_grn_sr  TYPE TABLE FOR CREATE i_materialdocumentitemtp\_serialnumber.
    DATA :lv_error     TYPE string,
          lv_grn_error TYPE string.

    DATA : lr_bdate TYPE r_bdate,
           lr_issue TYPE r_issueid.



    SELECT * FROM zfi_stock_trsfr
      WHERE pk_issueid  IN @lr_issue
      AND issue_date IN @lr_bdate
      AND trantype   IN (  'Transfer' , 'NULL' )
      INTO TABLE @DATA(lt_stock).
    IF sy-subrc = 0.

      SELECT product,productoldid FROM i_product
        FOR ALL ENTRIES IN @lt_stock
        WHERE productoldid = @lt_stock-pk_itemid
        INTO TABLE @DATA(lt_product).

      DATA(l_item) = lt_stock.
      SORT lt_stock ASCENDING BY pk_issueid.
      DELETE ADJACENT DUPLICATES FROM lt_stock COMPARING pk_issueid.

      LOOP AT lt_stock ASSIGNING FIELD-SYMBOL(<fs_stock>).

        IF <fs_stock>-fromplant <> <fs_stock>-toplant.

          APPEND VALUE #( %cid                       = |CID_HEADER_{ 1 }|
                          goodsmovementcode          = '04'
                          postingdate                = <fs_stock>-issue_date "sy-datum "'20251003' " ls_bill-billdate
                          documentdate               = <fs_stock>-issue_date "sy-datum "'20251003' " ls_bill-billdate
                          referencedocument          = 'R10'
                          materialdocumentheadertext = <fs_stock>-formattedissueno

                          " --- %control flags ---
                          %control-goodsmovementcode = cl_abap_behv=>flag_changed
                          %control-postingdate       = cl_abap_behv=>flag_changed
                          %control-documentdate      = cl_abap_behv=>flag_changed
                          %control-referencedocument = cl_abap_behv=>flag_changed )
                 TO lt_header.

          LOOP AT l_item ASSIGNING FIELD-SYMBOL(<fs_item>) WHERE pk_issueid = <fs_stock>-pk_issueid.

            DATA(lv_material) = VALUE #(  lt_product[ productoldid = <fs_item>-pk_itemid ]-product OPTIONAL ).

            APPEND VALUE #(
                %cid_ref = |CID_HEADER_{ 1 }|
                %target  = VALUE #( ( %cid                                  = |CID_ITM_{ sy-tabix }|
                                      plant                                 = <fs_item>-fromplant
                                      material                              = lv_material
                                      goodsmovementtype                     = '301'
                                      storagelocation                       = 'MN01' "<FS_ITEM>-fromstorageloc
                                      quantityinentryunit                   = <fs_item>-issuedqty
                                      quantityinbaseunit                    = <fs_item>-issuedqty
                                      entryunit                             = 'EA'
                                      batch                                 = <fs_item>-batchno
                                      issuingorreceivingplant               = <fs_item>-toplant
                                      issuingorreceivingstorageloc          = <fs_item>-tostorageloc
                                      issgorrcvgbatch                       = <fs_item>-batchno
                                      issgorrcvgmaterial                    = lv_material
*                                      CostCenter                            = <fs_mat_cal>-profit_center
                                      shelflifeexpirationdate                = <fs_item>-expdate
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
                                        %control-shelflifeexpirationdate     = cl_abap_behv=>flag_changed
                                      %control-costcenter                   = cl_abap_behv=>flag_changed ) ) )
                   TO lt_items_value.



            APPEND VALUE #(
%cid_ref = |CID_ITM_{ sy-tabix }|
%target =  VALUE #(
                  (  %cid = |CID_SERIAL_{ sy-tabix }|
                     serialnumber = <fs_item>-batchno
                      %control-serialnumber                 = cl_abap_behv=>flag_changed
                        ) )  )     TO lt_grn_sr.

          ENDLOOP.

        ELSEIF <fs_stock>-fromplant = <fs_stock>-toplant.

          APPEND VALUE #( %cid                       = |CID_HEADER_{ 1 }|
                          goodsmovementcode          = '04'
                          postingdate                = <fs_stock>-issue_date"sy-datum "'20251003' " ls_bill-billdate
                          documentdate               = <fs_stock>-issue_date "sy-datum "'20251003' " ls_bill-billdate
                          referencedocument          = 'R10'
                          materialdocumentheadertext = <fs_stock>-formattedissueno

                          " --- %control flags ---
                          %control-goodsmovementcode = cl_abap_behv=>flag_changed
                          %control-postingdate       = cl_abap_behv=>flag_changed
                          %control-documentdate      = cl_abap_behv=>flag_changed
                          %control-referencedocument = cl_abap_behv=>flag_changed )
                 TO lt_header.

          LOOP AT l_item ASSIGNING <fs_item> WHERE pk_issueid = <fs_stock>-pk_issueid.
            lv_material = VALUE #(  lt_product[ productoldid = <fs_item>-pk_itemid ]-product OPTIONAL ).
            APPEND VALUE #(
                %cid_ref = |CID_HEADER_{ 1 }|
                %target  = VALUE #( ( %cid                                  = |CID_ITM_{ sy-tabix }|
                                      plant                                 = <fs_item>-fromplant
                                      material                              = lv_material
                                      goodsmovementtype                     = '311'
                                      storagelocation                       = 'MN01'
                                      quantityinentryunit                   = <fs_item>-issuedqty
                                      quantityinbaseunit                    = <fs_item>-issuedqty
                                      entryunit                             = 'EA'
                                      batch                                 = <fs_item>-batchno
                                      issuingorreceivingplant               = <fs_item>-toplant
                                      issuingorreceivingstorageloc          = <fs_item>-tostorageloc
                                      issgorrcvgbatch                       = <fs_item>-batchno
                                      issgorrcvgmaterial                    = lv_material
*                                      CostCenter                            = <fs_mat_cal>-profit_center
                                     shelflifeexpirationdate                = <fs_item>-expdate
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
                                      %control-shelflifeexpirationdate     = cl_abap_behv=>flag_changed
                                      %control-costcenter                   = cl_abap_behv=>flag_changed ) ) )
                   TO lt_items_value.


            APPEND VALUE #(
%cid_ref = |CID_ITM_{ sy-tabix }|
%target =  VALUE #(
                   (  %cid = |CID_SERIAL_{ sy-tabix }|
                      serialnumber = <fs_item>-batchno
                       %control-serialnumber                 = cl_abap_behv=>flag_changed
                         ) )  )     TO lt_grn_sr.

          ENDLOOP.

        ENDIF.

        "---------------------------------------------------------------*
        " 3️⃣ Create Material Document header + items
        "---------------------------------------------------------------*
        MODIFY ENTITIES OF i_materialdocumenttp PRIVILEGED
               ENTITY materialdocument CREATE FROM lt_header
               ENTITY materialdocument CREATE BY \_materialdocumentitem FROM lt_items_value
               ENTITY materialdocumentitem CREATE BY \_serialnumber FROM lt_grn_sr
               " TODO: variable is assigned but never used (ABAP cleaner)
               MAPPED   DATA(ls_create_mapped)
               " TODO: variable is assigned but never used (ABAP cleaner)
               FAILED   DATA(ls_create_failed)
               " TODO: variable is assigned but never used (ABAP cleaner)
               REPORTED DATA(ls_create_reported).

        "---------------------------------------------------------------*
        " 4️⃣ Commit entities
        "---------------------------------------------------------------*
        COMMIT ENTITIES
               RESPONSE OF i_materialdocumenttp
               " TODO: variable is assigned but never used (ABAP cleaner)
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
               SET material_doc = @<keys_item>-materialdocument,
                    material_doc_yr = @<keys_item>-materialdocumentyear
             WHERE pk_issueid = @<fs_stock>-pk_issueid.
          ELSE.
            UPDATE zfi_stock_trsfr
            SET message = @lv_error
          WHERE pk_issueid = @<fs_stock>-pk_issueid.
          ENDIF.
        ENDLOOP.

        DATA(lv_material_doc) = <keys_item>-materialdocument.

        IF lv_material_doc IS INITIAL.
          ROLLBACK ENTITIES.
        ENDIF.

        CLEAR : lv_material,lv_material_doc.
      ENDLOOP.

    ENDIF.
    CLEAR: lt_header,lt_items_value,ls_create_mapped,
           ls_create_failed,ls_create_reported,commit_failed,commit_reported,
           lt_poitem,lt_pohdr,lt_grn_header,lt_grn_itm.

  ENDMETHOD.
ENDCLASS.
