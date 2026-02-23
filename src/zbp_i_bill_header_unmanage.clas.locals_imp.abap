CLASS lhc_zi_bill_header_unmanage DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zi_bill_header_unmanage RESULT result.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR zi_bill_header_unmanage RESULT result.

    METHODS create FOR MODIFY
      IMPORTING entities FOR CREATE zi_bill_header_unmanage.

    METHODS update FOR MODIFY
      IMPORTING entities FOR UPDATE zi_bill_header_unmanage.

    METHODS delete FOR MODIFY
      IMPORTING keys FOR DELETE zi_bill_header_unmanage.

    METHODS read FOR READ
      IMPORTING keys FOR READ zi_bill_header_unmanage RESULT result.

    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK zi_bill_header_unmanage.

    METHODS rba_item FOR READ
      IMPORTING keys_rba FOR READ zi_bill_header_unmanage\_item FULL result_requested RESULT result LINK association_links.

    METHODS cba_item FOR MODIFY
      IMPORTING entities_cba FOR CREATE zi_bill_header_unmanage\_item.

ENDCLASS.

CLASS lhc_zi_bill_header_unmanage IMPLEMENTATION.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD get_global_authorizations.
  ENDMETHOD.

  METHOD create.
  ENDMETHOD.

  METHOD update.
  ENDMETHOD.

  METHOD delete.
  ENDMETHOD.

  METHOD read.
  ENDMETHOD.

  METHOD lock.
  ENDMETHOD.

  METHOD rba_item.
  ENDMETHOD.

  METHOD cba_item.
  ENDMETHOD.

ENDCLASS.

CLASS lhc_zi_bill_item_unmanae DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS update FOR MODIFY
      IMPORTING entities FOR UPDATE zi_bill_item_unmanae.

    METHODS delete FOR MODIFY
      IMPORTING keys FOR DELETE zi_bill_item_unmanae.

    METHODS read FOR READ
      IMPORTING keys FOR READ zi_bill_item_unmanae RESULT result.

    METHODS rba_header FOR READ
      IMPORTING keys_rba FOR READ zi_bill_item_unmanae\_header FULL result_requested RESULT result LINK association_links.

ENDCLASS.

CLASS lhc_zi_bill_item_unmanae IMPLEMENTATION.

  METHOD update.
  ENDMETHOD.

  METHOD delete.
  ENDMETHOD.

  METHOD read.
  ENDMETHOD.

  METHOD rba_header.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_zi_bill_header_unmanage DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.

    METHODS finalize REDEFINITION.

    METHODS check_before_save REDEFINITION.

    METHODS save REDEFINITION.

    METHODS cleanup REDEFINITION.

    METHODS cleanup_finalize REDEFINITION.

ENDCLASS.

CLASS lsc_zi_bill_header_unmanage IMPLEMENTATION.

  METHOD finalize.
  ENDMETHOD.

  METHOD check_before_save.
  ENDMETHOD.

  METHOD save.
  ENDMETHOD.

  METHOD cleanup.
  ENDMETHOD.

  METHOD cleanup_finalize.
  ENDMETHOD.

ENDCLASS.
