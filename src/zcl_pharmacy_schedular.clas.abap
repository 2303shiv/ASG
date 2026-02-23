CLASS zcl_pharmacy_schedular DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
    INTERFACES if_apj_dt_exec_object .
    INTERFACES if_apj_rt_exec_object .
  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_PHARMACY_SCHEDULAR IMPLEMENTATION.


  METHOD if_apj_dt_exec_object~get_parameters.

  ENDMETHOD.


  METHOD if_apj_rt_exec_object~execute.

    DATA: application_log           TYPE REF TO if_bali_log,
          application_log_free_text TYPE REF TO if_bali_free_text_setter.

    DATA(lo_req) = NEW zcl_cust_to_gl_journal( ).
    TRY .
        lo_req->post_customer_to_gl( iv_date = sy-datum  ).

        SELECT COUNT( * ) FROM zfibill_netram  WHERE bill_date = @sy-datum
            AND posted = @abap_true
          INTO @DATA(lv_success_count).

        application_log  = cl_bali_log=>create_with_header( header =  cl_bali_header_setter=>create(
                                                                        object      = 'ZOBJ_HOSPITAL_BILL'
                                                                        subobject   = 'SCHEDULER'
*
                                                                      ) ).
        IF lv_success_count > 0 .
          application_log_free_text = cl_bali_free_text_setter=>create(
                                        severity =  if_bali_constants=>c_severity_status
                                        text     = 'Data Created Sucessfully'
                                      ).
        ELSE.
          application_log_free_text = cl_bali_free_text_setter=>create(
                                             severity =  if_bali_constants=>c_severity_error
                                             text     = 'No Data Found'
                                           ).
        ENDIF.

        application_log->add_item( item = application_log_free_text  ).
        cl_bali_log_db=>get_instance( )->save_log(
          log                        =  application_log
          assign_to_current_appl_job =  abap_true
        ).

      CATCH cx_root INTO DATA(lx_error)..

        " Log the error message to the Application Log
        TRY.
            application_log = cl_bali_log=>create_with_header(
                                          header = cl_bali_header_setter=>create( object = 'ZOBJ_HOSPITAL_BILL'
                                                                                  subobject = 'SCHEDULER' ) ).
            application_log_free_text = cl_bali_free_text_setter=>create(
                                                severity = if_bali_constants=>c_severity_error
                                                text     = |Error inserting data: { lx_error->get_text( ) }| ).


            application_log->add_item( item = application_log_free_text ).
            cl_bali_log_db=>get_instance( )->save_log(
                log                        = application_log
                assign_to_current_appl_job = abap_true  ).

          CATCH  cx_bali_runtime.
        ENDTRY.
        " Re-raise the exception to signal job failure to the framework
        RAISE EXCEPTION TYPE cx_apj_rt_content
          EXPORTING
            previous = lx_error.
        .

    ENDTRY.


  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.

  ENDMETHOD.
ENDCLASS.
