*&---------------------------------------------------------------------*
*& Objeto      : ZPP_CERT_DMS_MASIVO
*& Tipo        : Report
*& Descripcion : Consulta certificados y descarga originales DMS
*&---------------------------------------------------------------------*
*& Autor       : <NOMBRE PENDIENTE> (ZZMROMEO)
*& Fecha       : 10.12.2026
*& Ticket      : <TICKET PENDIENTE>
*& Orden (TR)  : N4DK934048
*& Tarea (TR)  : N4DK934061
*& Modulo SAP  : <MODULO SAP PENDIENTE>
*&---------------------------------------------------------------------*
*& HISTORIAL DE MODIFICACIONES
*&---------------------------------------------------------------------*
*& Fecha      | Autor     | Ticket             | Descripcion
*& ---------- | --------- | ------------------ | ----------------------
*& 10.12.2026 | ZZMROMEO | <TICKET PENDIENTE> | Creacion del informe
*& 10.12.2026 | ZZMROMEO | <TICKET PENDIENTE> | Carpetas de salida
*&---------------------------------------------------------------------*
*
* BORRADOR: no se ha validado una descarga correcta en un repositorio
* accesible. En N4D/202 una prueba de checkout devolvio 26/172.
* BAPI_DOCUMENT_CHECKOUTVIEW2 figura no liberada en N4D. Se utiliza en
* ABAP clasico; el usuario confirma que la politica permite su uso;
* no se ha identificado otra API liberada que resuelva este checkout.
* Su comportamiento, rutas, autorizaciones y politica deben comprobarse
* tambien en el sistema donde se ejecute. No es una solucion ABAP Cloud.
*
* Entrada: CSV UTF-8 sin cabecera, con dos campos sin comillas por linea:
* MATERIAL;CENTRO. El material debe estar en el formato interno del
* sistema. No se aplica relleno de ceros ni conversion por suposicion.
* Se ejecuta en dialogo SAP GUI para Windows y utiliza una carpeta local.
* >>> INI MOD <TICKET PENDIENTE> - ZZMROMEO - 10.12.2026
* Motivo: nueva organizacion de las carpetas de salida.
* Se sustituye el texto anterior:
* Cada ejecucion crea un directorio nuevo y uno por intento de original.
* No se reutilizan carpetas existentes.
* Cada ejecucion crea un directorio nuevo y, dentro de el,
* Centro_x\Material_y\Certificado_z. No se sobrescriben ficheros.
* <<< FIN MOD <TICKET PENDIENTE>
* El registro se graba en CSV en la carpeta de ejecucion y se muestra
* tambien en el ALV.
*
* Elementos de texto necesarios antes de ejecutar:
* 001 Error al leer el CSV.
* 002 Fila CSV invalida: se esperan material y centro.
* 003 Material o centro supera la longitud admitida.
* 004 No se han encontrado parejas validas en el CSV.
* 005 La carpeta de destino no existe o no es accesible.
* 006 No se puede crear la carpeta de ejecucion.
* 007 La carpeta de ejecucion ya existe; vuelva a intentarlo.
* 008 Consulta incompleta; revisar los mensajes de SAP.
* 009 No se han devuelto certificados para este usuario.
* 010 Certificado sin documentos DMS devueltos.
* 011 Documento DMS sin originales devueltos.
* 012 Nombre de original no valido para el PC.
* 013 No se puede crear la carpeta del original.
* 014 El fichero ya existe; no se ha sobrescrito.
* 015 SAP no confirma la descarga del original.
* 016 SAP no devuelve error, pero el fichero no aparece en destino.
* 017 Fichero encontrado en destino; integridad pendiente de verificar.
* 018 No se puede comprobar la existencia del fichero.
* 019 No se puede visualizar el resultado en ALV.
* 020 No se ha podido comprobar la carpeta de ejecucion.
* 021 No se ha podido guardar el registro CSV.
* 022 Descargado
* 023 Revisar
* 024 Sin fichero
* 025 Error
* 026 Centro
* 027 Material
* 028 Certificado
*
REPORT zpp_cert_dms_masivo.

PARAMETERS:
  p_csv TYPE rlgrap-filename LOWER CASE OBLIGATORY,
  p_dest TYPE rlgrap-filename LOWER CASE OBLIGATORY.

CLASS lcl_report DEFINITION FINAL.
  PUBLIC SECTION.
    "! Ejecuta la consulta y la descarga desde SAP GUI.
    "! @parameter iv_csv | Ruta del CSV en el equipo del usuario.
    "! @parameter iv_destination | Carpeta de salida existente en el PC.
    CLASS-METHODS run
      IMPORTING iv_csv         TYPE string
                iv_destination TYPE string.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_pair,
        row_number TYPE i,
        material   TYPE qcpr-matnr,
        plant      TYPE qcpr-werks,
      END OF ty_pair,
      ty_pairs TYPE STANDARD TABLE OF ty_pair WITH EMPTY KEY,
      BEGIN OF ty_result,
        system          TYPE sy-sysid,
        client          TYPE sy-mandt,
        row_number      TYPE i,
        material        TYPE qcpr-matnr,
        plant           TYPE qcpr-werks,
        certificate     TYPE qcpr-certno,
        certificate_type TYPE qcpr-zgtyp,
        documenttype    TYPE bapi_doc_draw2-documenttype,
        documentnumber  TYPE bapi_doc_draw2-documentnumber,
        documentpart    TYPE bapi_doc_draw2-documentpart,
        documentversion TYPE bapi_doc_draw2-documentversion,
        originaltype    TYPE bapi_doc_files2_keys-originaltype,
        application_id  TYPE bapi_doc_files2_keys-application_id,
        file_id         TYPE bapi_doc_files2_keys-file_id,
        original_name   TYPE bapi_doc_files2_keys-docfile,
        output_path     TYPE string,
        partial         TYPE abap_bool,
        result_type     TYPE bapiret2-type,
        message_id      TYPE bapiret2-id,
        message_number  TYPE bapiret2-number,
        message_parameter TYPE bapiret2-parameter,
        message_row     TYPE bapiret2-row,
        detail          TYPE string,
      END OF ty_result,
      ty_results TYPE STANDARD TABLE OF ty_result WITH EMPTY KEY,
      ty_links TYPE SORTED TABLE OF bapi_doc_drad_keys
        WITH NON-UNIQUE KEY objecttype objectkey,
      ty_files TYPE SORTED TABLE OF bapi_doc_files2_keys
        WITH NON-UNIQUE KEY documenttype documentnumber documentpart
                            documentversion,
      ty_seen_files TYPE HASHED TABLE OF bapi_doc_files2_keys
        WITH UNIQUE KEY documenttype documentnumber documentpart
                        documentversion originaltype application_id
                        file_id docfile.

    CONSTANTS gc_qcpr TYPE bapi_doc_seldrad-dokob VALUE 'QCPR'.
* >>> INI MOD <TICKET PENDIENTE> - ZZMROMEO - 10.12.2026
* Motivo: las carpetas ya no se numeran.
*    CLASS-DATA gv_sequence TYPE i.
* <<< FIN MOD <TICKET PENDIENTE>

    "! Lee y valida las parejas sin convertir el formato del material.
    "! @parameter iv_csv | Ruta del CSV en el PC.
    "! @parameter et_pairs | Parejas validas y numero de fila.
    "! @parameter ct_results | Errores de lectura y validacion.
    "! @parameter ev_ok | Indica si el fichero pudo leerse.
    CLASS-METHODS read_pairs
      IMPORTING iv_csv TYPE string
      EXPORTING et_pairs TYPE ty_pairs
                ev_ok TYPE abap_bool
      CHANGING ct_results TYPE ty_results.

    "! Crea un directorio nuevo para la ejecucion.
    "! @parameter iv_destination | Carpeta de salida existente.
    "! @parameter ev_run_directory | Carpeta exclusiva creada.
    "! @parameter ev_error | Mensaje de error traducible.
    "! @parameter ev_ok | Indica si se creo la carpeta.
    CLASS-METHODS create_run_directory
      IMPORTING iv_destination TYPE string
      EXPORTING ev_run_directory TYPE string
                ev_error TYPE string
                ev_ok TYPE abap_bool.

    "! Procesa una pareja y conserva mensajes y resultados parciales.
    "! @parameter is_pair | Pareja y fila del CSV.
    "! @parameter iv_run_directory | Carpeta de la ejecucion.
    "! @parameter ct_results | Registro acumulado.
    CLASS-METHODS process_pair
      IMPORTING is_pair TYPE ty_pair
                iv_run_directory TYPE string
      CHANGING ct_results TYPE ty_results.

    "! Intenta descargar un original en una carpeta nueva y verifica la ruta.
    "! @parameter is_file | Metadatos del original y clave DMS.
    "! @parameter iv_run_directory | Carpeta de la ejecucion.
    "! @parameter cs_result | Contexto y resultado del intento.
    CLASS-METHODS checkout_original
      IMPORTING is_file TYPE bapi_doc_files2_keys
                iv_run_directory TYPE string
      CHANGING cs_result TYPE ty_result.

* >>> INI MOD <TICKET PENDIENTE> - ZZMROMEO - 10.12.2026
* Motivo: crear y nombrar las carpetas centro\material\certificado.
    "! Crea la carpeta si todavia no existe.
    "! @parameter iv_directory | Ruta completa; la carpeta padre existe.
    "! @parameter rv_ok | Indica si la carpeta esta disponible.
    CLASS-METHODS ensure_directory
      IMPORTING iv_directory TYPE string
      RETURNING VALUE(rv_ok) TYPE abap_bool.

    "! Sustituye los caracteres no admitidos en nombres de carpeta.
    "! @parameter iv_name | Centro, material o certificado.
    "! @parameter rv_name | Nombre de carpeta valido en el PC.
    CLASS-METHODS safe_folder_name
      IMPORTING iv_name TYPE string
      RETURNING VALUE(rv_name) TYPE string.
* <<< FIN MOD <TICKET PENDIENTE>

    "! Obtiene solo el nombre del original, sin reutilizar rutas historicas.
    "! @parameter iv_docfile | Nombre o ruta almacenada en DMS.
    "! @parameter rv_name | Nombre seguro para el PC o valor inicial.
    CLASS-METHODS original_basename
      IMPORTING iv_docfile TYPE bapi_doc_files2_keys-docfile
      RETURNING VALUE(rv_name) TYPE string.

    "! Graba el registro de la ejecucion en un CSV local.
    "! @parameter iv_run_directory | Carpeta exclusiva de la ejecucion.
    "! @parameter ct_results | Registro y posible error de guardado.
    CLASS-METHODS write_log
      IMPORTING iv_run_directory TYPE string
      CHANGING ct_results TYPE ty_results.

    "! Escapa una celda de texto para un CSV separado por punto y coma.
    "! @parameter iv_text | Texto original.
    "! @parameter rv_text | Celda entre comillas con comillas duplicadas.
    CLASS-METHODS csv_cell
      IMPORTING iv_text TYPE string
      RETURNING VALUE(rv_text) TYPE string.

    "! Presenta el registro para su revision y exportacion desde el ALV.
    "! @parameter ct_results | Registro de consultas e intentos.
    CLASS-METHODS display_results
      CHANGING ct_results TYPE ty_results.
ENDCLASS.

CLASS lcl_report IMPLEMENTATION.
  METHOD run.
    DATA lt_pairs TYPE ty_pairs.
    DATA lt_results TYPE ty_results.
    DATA lv_run_directory TYPE string.
    DATA lv_error TYPE string.
    DATA lv_ok TYPE abap_bool.

    read_pairs( EXPORTING iv_csv = iv_csv
                IMPORTING et_pairs = lt_pairs ev_ok = lv_ok
                CHANGING ct_results = lt_results ).
    IF lv_ok = abap_false.
      display_results( CHANGING ct_results = lt_results ).
      RETURN.
    ENDIF.

    IF lt_pairs IS INITIAL.
      APPEND VALUE #( result_type = 'E' detail = TEXT-004 ) TO lt_results.
      display_results( CHANGING ct_results = lt_results ).
      RETURN.
    ENDIF.

    create_run_directory(
      EXPORTING iv_destination = iv_destination
      IMPORTING ev_run_directory = lv_run_directory
                ev_error = lv_error ev_ok = lv_ok ).
    IF lv_ok = abap_false.
      APPEND VALUE #( result_type = 'E' detail = lv_error ) TO lt_results.
      display_results( CHANGING ct_results = lt_results ).
      RETURN.
    ENDIF.

* >>> INI MOD <TICKET PENDIENTE> - ZZMROMEO - 10.12.2026
* Motivo: las carpetas ya no se numeran.
*    CLEAR gv_sequence.
* <<< FIN MOD <TICKET PENDIENTE>
    LOOP AT lt_pairs INTO DATA(ls_pair).
      process_pair( EXPORTING is_pair = ls_pair
                              iv_run_directory = lv_run_directory
                    CHANGING ct_results = lt_results ).
    ENDLOOP.
    LOOP AT lt_results ASSIGNING FIELD-SYMBOL(<result>).
      <result>-system = sy-sysid.
      <result>-client = sy-mandt.
    ENDLOOP.
* >>> INI MOD <TICKET PENDIENTE> - ZZMROMEO - 10.12.2026
* Motivo: presentar juntos los resultados de cada certificado.
    SORT lt_results STABLE BY plant material certificate
                              documenttype documentnumber
                              documentpart documentversion.
* <<< FIN MOD <TICKET PENDIENTE>
    write_log( EXPORTING iv_run_directory = lv_run_directory
               CHANGING ct_results = lt_results ).
    display_results( CHANGING ct_results = lt_results ).
  ENDMETHOD.

  METHOD read_pairs.
    DATA lt_lines TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    DATA lt_fields TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    DATA ls_pair TYPE ty_pair.
    DATA lv_mat_length TYPE i.
    DATA lv_plant_length TYPE i.

    cl_gui_frontend_services=>gui_upload(
      EXPORTING filename = iv_csv filetype = 'ASC' codepage = '4110'
      CHANGING data_tab = lt_lines
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      APPEND VALUE #( result_type = 'E' detail = TEXT-001 ) TO ct_results.
      RETURN.
    ENDIF.

    DESCRIBE FIELD ls_pair-material LENGTH lv_mat_length IN CHARACTER MODE.
    DESCRIBE FIELD ls_pair-plant LENGTH lv_plant_length IN CHARACTER MODE.
    LOOP AT lt_lines INTO DATA(lv_line).
      DATA(lv_row) = sy-tabix.
      IF lv_line IS INITIAL.
        CONTINUE.
      ENDIF.
      CLEAR lt_fields.
      SPLIT lv_line AT ';' INTO TABLE lt_fields.
      IF lines( lt_fields ) <> 2.
        APPEND VALUE #( row_number = lv_row result_type = 'E'
                        detail = TEXT-002 ) TO ct_results.
        CONTINUE.
      ENDIF.
      DATA(lv_material) = lt_fields[ 1 ].
      DATA(lv_plant) = lt_fields[ 2 ].
      CONDENSE: lv_material, lv_plant.
      IF lv_material IS INITIAL OR lv_plant IS INITIAL
         OR lv_material CS '"' OR lv_plant CS '"'.
        APPEND VALUE #( row_number = lv_row result_type = 'E'
                        detail = TEXT-002 ) TO ct_results.
        CONTINUE.
      ENDIF.
      IF lv_material CA space OR lv_plant CA space.
        APPEND VALUE #( row_number = lv_row result_type = 'E'
                        detail = TEXT-002 ) TO ct_results.
        CONTINUE.
      ENDIF.
      IF strlen( lv_material ) > lv_mat_length
         OR strlen( lv_plant ) > lv_plant_length.
        APPEND VALUE #( row_number = lv_row result_type = 'E'
                        detail = TEXT-003 ) TO ct_results.
        CONTINUE.
      ENDIF.
      CLEAR ls_pair.
      ls_pair-row_number = lv_row.
      ls_pair-material = lv_material.
      ls_pair-plant = lv_plant.
      APPEND ls_pair TO et_pairs.
    ENDLOOP.
    ev_ok = abap_true.
  ENDMETHOD.

  METHOD create_run_directory.
    DATA lv_exists TYPE abap_bool.
    DATA lv_rc TYPE i.
    DATA(lv_base) = iv_destination.

    cl_gui_frontend_services=>directory_exist(
      EXPORTING directory = lv_base
      RECEIVING result = lv_exists
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0 OR lv_exists = abap_false.
      ev_error = TEXT-005.
      RETURN.
    ENDIF.
    IF lv_base IS NOT INITIAL.
      DATA(lv_last) = strlen( lv_base ) - 1.
      IF lv_base+lv_last(1) <> '\'.
        lv_base = lv_base && '\'.
      ENDIF.
    ENDIF.
    ev_run_directory = |{ lv_base }DMS_{ sy-datum }_{ sy-uzeit }|.
    CLEAR lv_exists.
    cl_gui_frontend_services=>directory_exist(
      EXPORTING directory = ev_run_directory
      RECEIVING result = lv_exists
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      ev_error = TEXT-020.
      RETURN.
    ENDIF.
    IF lv_exists = abap_true.
      ev_error = TEXT-007.
      RETURN.
    ENDIF.
    cl_gui_frontend_services=>directory_create(
      EXPORTING directory = ev_run_directory
      CHANGING rc = lv_rc
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0 OR lv_rc <> 0.
      ev_error = TEXT-006.
      RETURN.
    ENDIF.
    ev_ok = abap_true.
  ENDMETHOD.

  METHOD process_pair.
    DATA lt_certificates TYPE STANDARD TABLE OF qcpr WITH EMPTY KEY.
    DATA lt_documents TYPE STANDARD TABLE OF bapi_doc_draw2 WITH EMPTY KEY.
    DATA lt_objectlinks TYPE STANDARD TABLE OF bapi_doc_drad_keys WITH EMPTY KEY.
    DATA lt_documentfiles TYPE STANDARD TABLE OF bapi_doc_files2_keys WITH EMPTY KEY.
    DATA lt_incomplete TYPE STANDARD TABLE OF qcpr WITH EMPTY KEY.
    DATA lt_messages TYPE STANDARD TABLE OF bapiret2 WITH EMPTY KEY.
    DATA lt_links TYPE ty_links.
    DATA lt_files TYPE ty_files.
    DATA lt_seen TYPE ty_seen_files.
    DATA lv_complete TYPE bapi_doc_aux-flag.
    DATA ls_return TYPE bapiret2.

    CALL FUNCTION 'Z_BAPI_QCPR_DMS_GET'
      EXPORTING iv_material = is_pair-material
                iv_plant = is_pair-plant
                iv_maxrows = 0
      IMPORTING ev_complete = lv_complete
                es_return = ls_return
      TABLES et_certificates = lt_certificates
             et_documents = lt_documents
             et_objectlinks = lt_objectlinks
             et_documentfiles = lt_documentfiles
             et_incomplete_certificates = lt_incomplete
             et_return = lt_messages.

    IF lv_complete IS INITIAL.
      APPEND VALUE #( row_number = is_pair-row_number
                      material = is_pair-material plant = is_pair-plant
                      result_type = COND #( WHEN ls_return-type IS INITIAL
                                           THEN 'W' ELSE ls_return-type )
                      message_id = ls_return-id
                      message_number = ls_return-number
                      message_parameter = ls_return-parameter
                      message_row = ls_return-row
                      detail = COND #( WHEN ls_return-message IS INITIAL
                                      THEN TEXT-008 ELSE ls_return-message ) )
        TO ct_results.
    ENDIF.
    LOOP AT lt_messages INTO DATA(ls_message).
* >>> INI MOD <TICKET PENDIENTE> - ZZMROMEO - 10.12.2026
* Motivo: no repetir el aviso 26/082; cada certificado sin DMS ya
* genera su propia fila.
      IF ls_message-type = 'I' AND ls_message-id = '26'
         AND ls_message-number = '082'.
        CONTINUE.
      ENDIF.
* <<< FIN MOD <TICKET PENDIENTE>
      APPEND VALUE #( row_number = is_pair-row_number
                      material = is_pair-material plant = is_pair-plant
                      result_type = ls_message-type message_id = ls_message-id
                      message_number = ls_message-number
                      message_parameter = ls_message-parameter
                      message_row = ls_message-row
                      detail = ls_message-message ) TO ct_results.
    ENDLOOP.
    IF lt_certificates IS INITIAL.
      IF lv_complete IS NOT INITIAL.
        APPEND VALUE #( row_number = is_pair-row_number
                        material = is_pair-material plant = is_pair-plant
                        result_type = 'I' detail = TEXT-009 ) TO ct_results.
      ENDIF.
      RETURN.
    ENDIF.

    lt_links = lt_objectlinks.
    lt_files = lt_documentfiles.
    LOOP AT lt_certificates INTO DATA(ls_certificate).
      DATA(lv_has_documents) = abap_false.
      DATA(lv_objectkey) = CONV bapi_doc_drad_keys-objectkey(
        ls_certificate-certno ).
      DATA(lv_partial) = xsdbool( line_exists(
        lt_incomplete[ certno = ls_certificate-certno ] ) ).
      CLEAR lt_seen.
      LOOP AT lt_links INTO DATA(ls_link)
        WHERE objecttype = gc_qcpr AND objectkey = lv_objectkey.
        lv_has_documents = abap_true.
        DATA(lv_has_originals) = abap_false.
        LOOP AT lt_files INTO DATA(ls_file)
          WHERE documenttype = ls_link-documenttype
            AND documentnumber = ls_link-documentnumber
            AND documentpart = ls_link-documentpart
            AND documentversion = ls_link-documentversion.
          lv_has_originals = abap_true.
          INSERT ls_file INTO TABLE lt_seen.
          IF sy-subrc <> 0.
            CONTINUE.
          ENDIF.
          DATA(ls_result) = VALUE ty_result(
            row_number = is_pair-row_number material = is_pair-material
            plant = is_pair-plant certificate = ls_certificate-certno
            certificate_type = ls_certificate-zgtyp
            documenttype = ls_file-documenttype
            documentnumber = ls_file-documentnumber
            documentpart = ls_file-documentpart
            documentversion = ls_file-documentversion
            originaltype = ls_file-originaltype
            application_id = ls_file-application_id file_id = ls_file-file_id
            original_name = original_basename( ls_file-docfile )
            partial = lv_partial ).
          checkout_original( EXPORTING is_file = ls_file
                                      iv_run_directory = iv_run_directory
                             CHANGING cs_result = ls_result ).
          APPEND ls_result TO ct_results.
        ENDLOOP.
        IF lv_has_originals = abap_false.
          APPEND VALUE #( row_number = is_pair-row_number
                          material = is_pair-material plant = is_pair-plant
                          certificate = ls_certificate-certno
                          certificate_type = ls_certificate-zgtyp
                          documenttype = ls_link-documenttype
                          documentnumber = ls_link-documentnumber
                          documentpart = ls_link-documentpart
                          documentversion = ls_link-documentversion
                          partial = lv_partial result_type = 'I'
                          detail = TEXT-011 ) TO ct_results.
        ENDIF.
      ENDLOOP.
      IF lv_has_documents = abap_false.
        APPEND VALUE #( row_number = is_pair-row_number
                        material = is_pair-material plant = is_pair-plant
                        certificate = ls_certificate-certno
                        certificate_type = ls_certificate-zgtyp
                        partial = lv_partial result_type = 'I'
                        detail = TEXT-010 ) TO ct_results.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD original_basename.
    DATA(lv_path) = CONV string( iv_docfile ).
    DATA lt_segments TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    REPLACE ALL OCCURRENCES OF '/' IN lv_path WITH '\'.
    SPLIT lv_path AT '\' INTO TABLE lt_segments.
    IF lt_segments IS INITIAL.
      RETURN.
    ENDIF.
    rv_name = lt_segments[ lines( lt_segments ) ].
    IF rv_name IS INITIAL OR rv_name = '.' OR rv_name = '..'
       OR rv_name CA '\/:*?"<>|'.
      CLEAR rv_name.
    ENDIF.
  ENDMETHOD.

* >>> INI MOD <TICKET PENDIENTE> - ZZMROMEO - 10.12.2026
* Motivo: crear y nombrar las carpetas centro\material\certificado.
  METHOD ensure_directory.
    DATA lv_exists TYPE abap_bool.
    DATA lv_rc TYPE i.

    cl_gui_frontend_services=>directory_exist(
      EXPORTING directory = iv_directory
      RECEIVING result = lv_exists
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    IF lv_exists = abap_false.
      cl_gui_frontend_services=>directory_create(
        EXPORTING directory = iv_directory
        CHANGING rc = lv_rc
        EXCEPTIONS OTHERS = 1 ).
      IF sy-subrc <> 0 OR lv_rc <> 0.
        RETURN.
      ENDIF.
    ENDIF.
    rv_ok = abap_true.
  ENDMETHOD.

  METHOD safe_folder_name.
    DATA(lv_forbidden) = `\/:*?"<>|`.

    rv_name = iv_name.
    DO strlen( lv_forbidden ) TIMES.
      DATA(lv_offset) = sy-index - 1.
      REPLACE ALL OCCURRENCES OF lv_forbidden+lv_offset(1)
        IN rv_name WITH '_'.
    ENDDO.
    IF rv_name IS INITIAL.
      rv_name = '_'.
    ENDIF.
  ENDMETHOD.
* <<< FIN MOD <TICKET PENDIENTE>

  METHOD checkout_original.
    DATA lv_exists TYPE abap_bool.
* >>> INI MOD <TICKET PENDIENTE> - ZZMROMEO - 10.12.2026
* Motivo: la creacion de carpetas pasa a ensure_directory.
*    DATA lv_rc TYPE i.
* <<< FIN MOD <TICKET PENDIENTE>
    DATA ls_checkout TYPE bapi_doc_files2.
    DATA ls_return TYPE bapiret2.
    DATA lt_checked_out TYPE STANDARD TABLE OF bapi_doc_files2 WITH EMPTY KEY.

    DATA(lv_name) = original_basename( is_file-docfile ).
    IF lv_name IS INITIAL.
      cs_result-result_type = 'E'.
      cs_result-detail = TEXT-012.
      RETURN.
    ENDIF.

* >>> INI MOD <TICKET PENDIENTE> - ZZMROMEO - 10.12.2026
* Motivo: carpetas centro\material\certificado en lugar de numeradas.
* Se sustituye la creacion anterior de una carpeta por intento:
*    gv_sequence = gv_sequence + 1.
*    DATA(lv_directory) = iv_run_directory && '\' && |{ gv_sequence }|.
    DATA lt_folders TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    DATA(lv_directory) = iv_run_directory.
    lt_folders = VALUE #(
      ( safe_folder_name( |{ 'Centro'(026) }_{ cs_result-plant }| ) )
      ( safe_folder_name(
          |{ 'Material'(027) }_{ cs_result-material }| ) )
      ( safe_folder_name(
          |{ 'Certificado'(028) }_{ cs_result-certificate }| ) ) ).
    LOOP AT lt_folders INTO DATA(lv_folder).
      lv_directory = lv_directory && '\' && lv_folder.
      IF ensure_directory( lv_directory ) = abap_false.
        cs_result-output_path = lv_directory.
        cs_result-result_type = 'E'.
        cs_result-detail = TEXT-013.
        RETURN.
      ENDIF.
    ENDLOOP.
    cs_result-output_path = lv_directory && '\' && lv_name.

*   Si el certificado ya tiene un fichero con ese nombre, se antepone
*   la clave del DMS para no sobrescribirlo.
    cl_gui_frontend_services=>file_exist(
      EXPORTING file = cs_result-output_path
      RECEIVING result = lv_exists
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc = 0 AND lv_exists = abap_true.
      DATA(lv_docnumber) = CONV string( is_file-documentnumber ).
      SHIFT lv_docnumber LEFT DELETING LEADING '0'.
      lv_name = |{ lv_docnumber }_{ is_file-documentpart }_|
             && |{ is_file-documentversion }_{ lv_name }|.
      cs_result-output_path = lv_directory && '\' && lv_name.
    ENDIF.
* <<< FIN MOD <TICKET PENDIENTE>

    CLEAR lv_exists.
    cl_gui_frontend_services=>file_exist(
      EXPORTING file = cs_result-output_path
      RECEIVING result = lv_exists
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      cs_result-result_type = 'E'.
      cs_result-detail = TEXT-018.
      RETURN.
    ENDIF.
    IF lv_exists = abap_true.
      cs_result-result_type = 'E'.
      cs_result-detail = TEXT-014.
      RETURN.
    ENDIF.

    ls_checkout = CORRESPONDING #( is_file ).
    ls_checkout-docfile = lv_name.
* >>> INI MOD <TICKET PENDIENTE> - ZZMROMEO - 10.12.2026
* Motivo: la BAPI une ruta y nombre; sin la barra final el fichero se
* guarda fuera de su carpeta, con el nombre de esta como prefijo.
* Se sustituyen las sentencias anteriores:
*    DATA(lv_originalpath) = CONV bapi_doc_aux-filename( lv_directory ).
*    IF strlen( lv_directory ) > strlen( lv_originalpath ).
    DATA(lv_checkout_path) = lv_directory && '\'.
    DATA(lv_originalpath) = CONV bapi_doc_aux-filename( lv_checkout_path ).
    IF strlen( lv_checkout_path ) > strlen( lv_originalpath ).
* <<< FIN MOD <TICKET PENDIENTE>
      cs_result-result_type = 'E'.
      cs_result-detail = TEXT-013.
      RETURN.
    ENDIF.

    CALL FUNCTION 'BAPI_DOCUMENT_CHECKOUTVIEW2'
      EXPORTING documenttype = is_file-documenttype
                documentnumber = is_file-documentnumber
                documentpart = is_file-documentpart
                documentversion = is_file-documentversion
                documentfile = ls_checkout
                getstructure = space
                getcomponents = space
                originalpath = lv_originalpath
                getheader = abap_true
      IMPORTING return = ls_return
      TABLES documentfiles = lt_checked_out.

    cs_result-message_id = ls_return-id.
    cs_result-message_number = ls_return-number.
    IF ls_return-type CA 'AEXW'.
      cs_result-result_type = ls_return-type.
      cs_result-detail = COND #( WHEN ls_return-message IS INITIAL
                                THEN TEXT-015 ELSE ls_return-message ).
      RETURN.
    ENDIF.
    CLEAR lv_exists.
    cl_gui_frontend_services=>file_exist(
      EXPORTING file = cs_result-output_path
      RECEIVING result = lv_exists
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      cs_result-result_type = 'E'.
      cs_result-detail = TEXT-018.
    ELSEIF lv_exists = abap_false.
      cs_result-result_type = 'E'.
      cs_result-detail = TEXT-016.
    ELSE.
      cs_result-result_type = 'S'.
      cs_result-detail = TEXT-017.
    ENDIF.
*   Checkout para visualizacion: no se ejecuta COMMIT ni ROLLBACK.
  ENDMETHOD.

  METHOD csv_cell.
    rv_text = iv_text.
    REPLACE ALL OCCURRENCES OF '"' IN rv_text WITH '""'.
    rv_text = '"' && rv_text && '"'.
  ENDMETHOD.

  METHOD write_log.
    DATA lt_csv TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    DATA lv_exists TYPE abap_bool.
    DATA(lv_logfile) = iv_run_directory && '\resultados.csv'.

    cl_gui_frontend_services=>file_exist(
      EXPORTING file = lv_logfile
      RECEIVING result = lv_exists
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0 OR lv_exists = abap_true.
      APPEND VALUE #( system = sy-sysid client = sy-mandt
                      result_type = 'E' detail = TEXT-021 ) TO ct_results.
      RETURN.
    ENDIF.

* >>> INI MOD <TICKET PENDIENTE> - ZZMROMEO - 10.12.2026
* Motivo: estado legible y datos principales en las primeras columnas.
* Se sustituye la composicion anterior:
*    APPEND 'SISTEMA;MANDANTE;FILA;MATERIAL;CENTRO;CERTIFICADO;TIPO_CERTIFICADO;'
*        && 'TIPO_DMS;NUMERO_DMS;PARTE;VERSION;TIPO_ORIGINAL;ID_APLICACION;'
*        && 'ID_FICHERO;ORIGINAL;RUTA;PARCIAL;TIPO_RESULTADO;ID_MENSAJE;'
*        && 'NUM_MENSAJE;PARAMETRO_MENSAJE;FILA_MENSAJE;DETALLE' TO lt_csv.
*    LOOP AT ct_results INTO DATA(ls_result).
*      DATA(lv_line) = csv_cell( CONV string( ls_result-system ) ) && ';'
*        && csv_cell( CONV string( ls_result-client ) ) && ';'
*        && csv_cell( |{ ls_result-row_number }| ) && ';'
*        && csv_cell( CONV string( ls_result-material ) ) && ';'
*        && csv_cell( CONV string( ls_result-plant ) ) && ';'
*        && csv_cell( COND string( WHEN ls_result-certificate IS INITIAL
*                                  THEN ``
*                                  ELSE CONV string( ls_result-certificate ) ) ) && ';'
*        && csv_cell( CONV string( ls_result-certificate_type ) ) && ';'
*        && csv_cell( CONV string( ls_result-documenttype ) ) && ';'
*        && csv_cell( CONV string( ls_result-documentnumber ) ) && ';'
*        && csv_cell( CONV string( ls_result-documentpart ) ) && ';'
*        && csv_cell( CONV string( ls_result-documentversion ) ) && ';'
*        && csv_cell( CONV string( ls_result-originaltype ) ) && ';'
*        && csv_cell( CONV string( ls_result-application_id ) ) && ';'
*        && csv_cell( CONV string( ls_result-file_id ) ) && ';'
*        && csv_cell( CONV string( ls_result-original_name ) ) && ';'
*        && csv_cell( ls_result-output_path ) && ';'
*        && csv_cell( CONV string( ls_result-partial ) ) && ';'
*        && csv_cell( CONV string( ls_result-result_type ) ) && ';'
*        && csv_cell( CONV string( ls_result-message_id ) ) && ';'
*        && csv_cell( COND string( WHEN ls_result-message_id IS INITIAL
*                                  THEN ``
*                                  ELSE CONV string( ls_result-message_number ) ) ) && ';'
*        && csv_cell( CONV string( ls_result-message_parameter ) ) && ';'
*        && csv_cell( COND string( WHEN ls_result-message_row IS INITIAL
*                                  THEN `` ELSE |{ ls_result-message_row }| ) ) && ';'
*        && csv_cell( ls_result-detail ).
*      APPEND lv_line TO lt_csv.
*    ENDLOOP.
    APPEND 'ESTADO;CENTRO;MATERIAL;CERTIFICADO;TIPO_CERTIFICADO;'
        && 'TIPO_DMS;NUMERO_DMS;PARTE;VERSION;FICHERO;DETALLE;RUTA;'
        && 'PARCIAL;TIPO_RESULTADO;ID_MENSAJE;NUM_MENSAJE;'
        && 'PARAMETRO_MENSAJE;FILA_MENSAJE;TIPO_ORIGINAL;ID_APLICACION;'
        && 'ID_FICHERO;FILA_CSV;SISTEMA;MANDANTE' TO lt_csv.
    LOOP AT ct_results INTO DATA(ls_result).
      DATA(lv_status) = COND string(
        WHEN ls_result-result_type = 'S' THEN 'Descargado'(022)
        WHEN ls_result-result_type = 'W' THEN 'Revisar'(023)
        WHEN ls_result-result_type = 'I' THEN 'Sin fichero'(024)
        ELSE 'Error'(025) ).
      DATA(lv_line) = csv_cell( lv_status ) && ';'
        && csv_cell( CONV string( ls_result-plant ) ) && ';'
        && csv_cell( CONV string( ls_result-material ) ) && ';'
        && csv_cell( COND string( WHEN ls_result-certificate IS INITIAL
                                  THEN ``
                                  ELSE CONV string( ls_result-certificate ) ) ) && ';'
        && csv_cell( CONV string( ls_result-certificate_type ) ) && ';'
        && csv_cell( CONV string( ls_result-documenttype ) ) && ';'
        && csv_cell( CONV string( ls_result-documentnumber ) ) && ';'
        && csv_cell( CONV string( ls_result-documentpart ) ) && ';'
        && csv_cell( CONV string( ls_result-documentversion ) ) && ';'
        && csv_cell( CONV string( ls_result-original_name ) ) && ';'
        && csv_cell( ls_result-detail ) && ';'
        && csv_cell( ls_result-output_path ) && ';'
        && csv_cell( CONV string( ls_result-partial ) ) && ';'
        && csv_cell( CONV string( ls_result-result_type ) ) && ';'
        && csv_cell( CONV string( ls_result-message_id ) ) && ';'
        && csv_cell( COND string( WHEN ls_result-message_id IS INITIAL
                                  THEN ``
                                  ELSE CONV string( ls_result-message_number ) ) ) && ';'
        && csv_cell( CONV string( ls_result-message_parameter ) ) && ';'
        && csv_cell( COND string( WHEN ls_result-message_row IS INITIAL
                                  THEN `` ELSE |{ ls_result-message_row }| ) ) && ';'
        && csv_cell( CONV string( ls_result-originaltype ) ) && ';'
        && csv_cell( CONV string( ls_result-application_id ) ) && ';'
        && csv_cell( CONV string( ls_result-file_id ) ) && ';'
        && csv_cell( |{ ls_result-row_number }| ) && ';'
        && csv_cell( CONV string( ls_result-system ) ) && ';'
        && csv_cell( CONV string( ls_result-client ) ).
      APPEND lv_line TO lt_csv.
    ENDLOOP.
* <<< FIN MOD <TICKET PENDIENTE>

    cl_gui_frontend_services=>gui_download(
      EXPORTING filename = lv_logfile filetype = 'ASC' codepage = '4110'
      CHANGING data_tab = lt_csv
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      APPEND VALUE #( system = sy-sysid client = sy-mandt
                      result_type = 'E' output_path = lv_logfile
                      detail = TEXT-021 ) TO ct_results.
    ENDIF.
  ENDMETHOD.

  METHOD display_results.
    TRY.
        cl_salv_table=>factory( IMPORTING r_salv_table = DATA(lo_alv)
                                CHANGING t_table = ct_results ).
        DATA(lo_functions) = lo_alv->get_functions( ).
        lo_functions->set_all( abap_true ).
        lo_alv->display( ).
      CATCH cx_salv_msg.
        MESSAGE TEXT-019 TYPE 'S' DISPLAY LIKE 'E'.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

START-OF-SELECTION.
  lcl_report=>run( iv_csv = CONV string( p_csv )
                   iv_destination = CONV string( p_dest ) ).
