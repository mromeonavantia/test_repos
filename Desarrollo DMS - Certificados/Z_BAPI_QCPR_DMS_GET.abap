*&---------------------------------------------------------------------*
*& Objeto      : Z_BAPI_QCPR_DMS_GET
*& Tipo        : Modulo de funciones con acceso remoto
*& Descripcion : Consulta certificados y sus documentos DMS
*&---------------------------------------------------------------------*
*& Autor       : <NOMBRE PENDIENTE> (ZZPGARCIA)
*& Fecha       : 10.12.2026
*& Ticket      : <TICKET PENDIENTE>
*& Orden (TR)  : N4DK934048
*& Modulo SAP  : <MODULO SAP PENDIENTE>
*&---------------------------------------------------------------------*
*& HISTORIAL DE MODIFICACIONES
*&---------------------------------------------------------------------*
*& Fecha      | Autor              | Ticket             | Descripcion
*& ---------- | ------------------ | ------------------ | ---------------
*& 10.12.2026 | ZZPGARCIA | <TICKET PENDIENTE> | Creacion
*& 10.12.2026 | ZZPGARCIA | <TICKET PENDIENTE> | Autorizaciones QC55
*& 10.12.2026 | ZZPGARCIA | <TICKET PENDIENTE> | Certificados sin DMS
*& 10.12.2026 | ZZPGARCIA | <TICKET PENDIENTE> | Prueba positiva N4D
*&---------------------------------------------------------------------*
*
* INTERFAZ DEL MODULO EN FORMATO ADT:
*
* Atributo: modulo de acceso remoto. Pasar IMPORTING y EXPORTING por valor.
*
* IMPORTING
*   IV_MATERIAL   TYPE QCPR-MATNR             obligatorio
*   IV_PLANT      TYPE QCPR-WERKS             obligatorio
*   IV_MAXROWS    TYPE BAPI_DOC_AUX-MAXROWS   opcional, valor inicial 0
*
* EXPORTING
*   EV_COMPLETE   TYPE BAPI_DOC_AUX-FLAG
*   ES_RETURN     TYPE BAPIRET2
*
* TABLES, utilizando las estructuras DDIC estandar:
*   ET_CERTIFICATES             STRUCTURE QCPR
*   ET_DOCUMENTS                STRUCTURE BAPI_DOC_DRAW2
*   ET_OBJECTLINKS              STRUCTURE BAPI_DOC_DRAD_KEYS
*   ET_DOCUMENTFILES            STRUCTURE BAPI_DOC_FILES2_KEYS
*   ET_INCOMPLETE_CERTIFICATES  STRUCTURE QCPR
*   ET_RETURN                   STRUCTURE BAPIRET2
*
* >>> INI MOD <TICKET PENDIENTE> - ZZPGARCIA - 10.12.2026
* Motivo: documentar un caso positivo verificado en N4D/202.
* PRUEBA MANUAL EN SE37, N4D/202:
*   IV_MATERIAL = 137618270, IV_PLANT = 2243, IV_MAXROWS = 0 o 50.
*   Se obtuvieron cinco certificados, entre ellos 100000277404, y un DMS:
*   CER / 20000001109395 / 000 / 00, con metadatos de un original.
*   Los otros cuatro certificados devolvieron informacion 26/082 sin DMS.
*   Los resultados dependen de los datos y permisos del usuario.
* <<< FIN MOD <TICKET PENDIENTE>
*
* CONTRATO:
* - Una peticion corresponde a un unico par material/centro. IV_MATERIAL
*   debe llegar con el formato interno de SAP; verificar la conversion de
*   materiales numericos y largos en el sistema de destino.
*   En la prueba N4D anterior el valor valido es 137618270 sin ceros
*   anadidos; no aplicar relleno de ceros sin comprobar la conversion.
* - ET_CERTIFICATES contiene MANDT, CERTNO, ZGTYP, MATNR, WERKS, CHARG y
*   STATUS; los demas campos de QCPR no se seleccionan y quedan iniciales.
* - ET_OBJECTLINKS conserva solo los enlaces QCPR de los certificados
*   solicitados. Sus claves de documento relacionan ET_DOCUMENTS y
*   ET_DOCUMENTFILES con OBJECTKEY = CERTNO. Un documento compartido
*   puede aparecer varias veces; no se eliminan sus relaciones.
* - ET_DOCUMENTFILES contiene metadatos. No descarga el contenido.
* - EV_COMPLETE = X indica que no se recibieron errores/avisos, no se
*   alcanzo un limite positivo, no faltan documentos respecto a FOUNDROWS
*   y todos los documentos devueltos tienen su enlace de certificado.
*   No garantiza que seleccion, versiones o autorizaciones coincidan con
*   QC55, ni que los originales sean accesibles para su descarga.
* - Si EV_COMPLETE esta vacio, ET_INCOMPLETE_CERTIFICATES identifica los
*   certificados afectados. Los datos parciales se devuelven igualmente.
*   ET_RETURN recoge los mensajes de SAP y avisos tecnicos con PARAMETER
*   y ROW; cuando un aviso no tiene texto, esos campos identifican causa
*   y posicion del certificado. ES_RETURN resume el estado general.
* - El mensaje 26/082 con resultado vacio se devuelve como informacion:
*   la BAPI estandar lo utiliza cuando no encuentra documentos.
* - IV_MAXROWS se aplica por certificado. Si es positivo y FOUNDROWS
*   alcanza el limite, el certificado se marca como incompleto de forma
*   conservadora. Con 0 se obtuvieron cinco documentos en la prueba N4Q
*   y un documento en la prueba positiva N4D; validar volumenes mayores.
* - Se comprueban S_TCODE/QC55 y Q_CERT_IN por tipo y centro. Si falta
*   B_BUP_PCPT/03, se excluyen proveedores bloqueados, como en QC55.
*   Validar estos controles con Seguridad en el sistema de destino.
* - La seleccion no reproduce el filtrado de movimientos anulados ni
*   la comprobacion de documentos de material inexistentes de QC55.
* - Operaciones de lectura: no se realiza COMMIT ni ROLLBACK para no
*   alterar la unidad de trabajo del programa que llame al modulo.
*
* ESTANDAR Y LIMITACIONES:
* - No se ha identificado una BAPI estandar para listar certificados de
*   aprovisionamiento por material y centro; por eso se lee QCPR.
* - BAPI_DOCUMENT_GETLIST2 se ha probado en N4Q con QCPR/100000313791,
*   pero en SE37 de N4Q figura como "No liberado". Su uso se incluye
*   por peticion expresa, como borrador justificado; verificar politica
*   y estado de liberacion en cada sistema antes de su utilizacion.
* - Borrador para ABAP clasico 7.40 SP08 o posterior, no ABAP Cloud.
*   Verificar version, sintaxis, SLIN, ATC y autorizaciones en destino.
* - El nombre propuesto identifica un RFC propio; registrar y liberar la
*   interfaz como BAPI en BOR si se exige una BAPI formal.
*
FUNCTION z_bapi_qcpr_dms_get
  IMPORTING
    VALUE(iv_material) TYPE qcpr-matnr
    VALUE(iv_plant) TYPE qcpr-werks
    VALUE(iv_maxrows) TYPE bapi_doc_aux-maxrows DEFAULT 0
  EXPORTING
    VALUE(ev_complete) TYPE bapi_doc_aux-flag
    VALUE(es_return) TYPE bapiret2
  TABLES
    et_certificates LIKE qcpr
    et_documents LIKE bapi_doc_draw2
    et_objectlinks LIKE bapi_doc_drad_keys
    et_documentfiles LIKE bapi_doc_files2_keys
    et_incomplete_certificates LIKE qcpr
    et_return LIKE bapiret2.

* >>> INI MOD <TICKET PENDIENTE> - ZZPGARCIA - 10.12.2026
* Motivo: utilizar los controles funcionales de QC55.
  CONSTANTS:
    gc_object_type TYPE bapi_doc_seldrad-dokob VALUE 'QCPR',
    gc_tcode       TYPE c LENGTH 20 VALUE 'QC55',
    gc_activity    TYPE c LENGTH 2 VALUE '03',
    gc_no_docs_id  TYPE bapiret2-id VALUE '26',
    gc_no_docs_no  TYPE bapiret2-number VALUE '082'.
* <<< FIN MOD <TICKET PENDIENTE>

  TYPES:
    BEGIN OF ty_document_key,
      documenttype    TYPE bapi_doc_draw2-documenttype,
      documentnumber  TYPE bapi_doc_draw2-documentnumber,
      documentpart    TYPE bapi_doc_draw2-documentpart,
      documentversion TYPE bapi_doc_draw2-documentversion,
    END OF ty_document_key,
    ty_document_keys TYPE HASHED TABLE OF ty_document_key
      WITH UNIQUE KEY documenttype documentnumber documentpart documentversion.

* >>> INI MOD <TICKET PENDIENTE> - ZZPGARCIA - 10.12.2026
* Motivo: conservar la autorizacion por tipo de certificado y centro.
  TYPES:
    BEGIN OF ty_certificate_auth,
      certificate_type TYPE qcpr-zgtyp,
      allowed          TYPE abap_bool,
    END OF ty_certificate_auth,
    ty_certificate_auths TYPE HASHED TABLE OF ty_certificate_auth
      WITH UNIQUE KEY certificate_type.
* <<< FIN MOD <TICKET PENDIENTE>

  DATA:
    lt_certificates TYPE STANDARD TABLE OF qcpr WITH EMPTY KEY,
    lt_selection    TYPE STANDARD TABLE OF bapi_doc_seldrad WITH EMPTY KEY,
    lt_documents    TYPE STANDARD TABLE OF bapi_doc_draw2 WITH EMPTY KEY,
    lt_objectlinks  TYPE STANDARD TABLE OF bapi_doc_drad_keys WITH EMPTY KEY,
    lt_files        TYPE STANDARD TABLE OF bapi_doc_files2_keys WITH EMPTY KEY,
    lt_messages     TYPE STANDARD TABLE OF bapiret2 WITH EMPTY KEY,
    lt_document_keys TYPE ty_document_keys,
    ls_bapi_return  TYPE bapiret2,
    lv_object_key   TYPE bapi_doc_seldrad-objky,
    lv_foundrows    TYPE bapi_doc_aux-maxrows,
    lv_cert_index   TYPE sy-tabix,
    lv_incomplete   TYPE abap_bool,
    lv_any_error    TYPE abap_bool,
    lv_link_missing TYPE abap_bool.

* >>> INI MOD <TICKET PENDIENTE> - ZZPGARCIA - 10.12.2026
* Motivo: aplicar los filtros de autorizacion antes de devolver datos.
  DATA:
    lt_authorized_certificates TYPE STANDARD TABLE OF qcpr WITH EMPTY KEY,
    lt_blocked_selection TYPE RANGE OF qcpr-cvp_xblck,
    lt_certificate_auths TYPE ty_certificate_auths.
* <<< FIN MOD <TICKET PENDIENTE>

  CLEAR: ev_complete, es_return,
         et_certificates[], et_documents[], et_objectlinks[],
         et_documentfiles[], et_incomplete_certificates[], et_return[].

  IF iv_material IS INITIAL OR iv_plant IS INITIAL.
    es_return-type = 'E'.
    IF iv_material IS INITIAL.
      es_return-parameter = 'IV_MATERIAL'.
    ELSE.
      es_return-parameter = 'IV_PLANT'.
    ENDIF.
    MESSAGE e055(00) INTO es_return-message.
    es_return-id = sy-msgid.
    es_return-number = sy-msgno.
    RETURN.
  ENDIF.

  IF iv_maxrows < 0.
    es_return-type = 'E'.
    es_return-parameter = 'IV_MAXROWS'.
    MESSAGE e002(00) INTO es_return-message.
    es_return-id = sy-msgid.
    es_return-number = sy-msgno.
    RETURN.
  ENDIF.

  AUTHORITY-CHECK OBJECT 'S_TCODE'
    ID 'TCD' FIELD gc_tcode.
  IF sy-subrc <> 0.
    es_return-type = 'E'.
    es_return-parameter = 'S_TCODE'.
    es_return-message_v1 = gc_tcode.
    MESSAGE e172(00) WITH gc_tcode INTO es_return-message.
    es_return-id = sy-msgid.
    es_return-number = sy-msgno.
    RETURN.
  ENDIF.

* >>> INI MOD <TICKET PENDIENTE> - ZZPGARCIA - 10.12.2026
* Motivo: excluir datos de proveedores bloqueados cuando QC55 los oculta.
  AUTHORITY-CHECK OBJECT 'B_BUP_PCPT'
    ID 'ACTVT' FIELD gc_activity.
  IF sy-subrc <> 0.
    lt_blocked_selection = VALUE #( ( sign = 'I' option = 'EQ'
                                      low = abap_false ) ).
  ENDIF.
* <<< FIN MOD <TICKET PENDIENTE>

  TRY.
      SELECT mandt, certno, zgtyp, matnr, werks, charg, status
        FROM qcpr
        WHERE matnr = @iv_material
          AND werks = @iv_plant
* >>> INI MOD <TICKET PENDIENTE> - ZZPGARCIA - 10.12.2026
* Motivo: aplicar la seleccion de proveedores permitida para el usuario.
          AND cvp_xblck IN @lt_blocked_selection
* <<< FIN MOD <TICKET PENDIENTE>
        ORDER BY PRIMARY KEY
        INTO CORRESPONDING FIELDS OF TABLE @lt_certificates.
    CATCH cx_sy_open_sql_db INTO DATA(lx_sql).
      es_return-type = 'E'.
      es_return-parameter = 'QCPR'.
      es_return-message = lx_sql->get_text( ).
      RETURN.
  ENDTRY.

* >>> INI MOD <TICKET PENDIENTE> - ZZPGARCIA - 10.12.2026
* Motivo: aplicar Q_CERT_IN por tipo y centro, como en QC55.
  LOOP AT lt_certificates INTO DATA(ls_candidate).
    READ TABLE lt_certificate_auths INTO DATA(ls_certificate_auth)
      WITH TABLE KEY certificate_type = ls_candidate-zgtyp.
    IF sy-subrc <> 0.
      CLEAR ls_certificate_auth.
      ls_certificate_auth-certificate_type = ls_candidate-zgtyp.
      IF ls_candidate-zgtyp IS INITIAL.
        AUTHORITY-CHECK OBJECT 'Q_CERT_IN'
          ID 'ACTVT' FIELD gc_activity
          ID 'QCERTTYP' DUMMY
          ID 'WERKS' FIELD ls_candidate-werks.
      ELSE.
        AUTHORITY-CHECK OBJECT 'Q_CERT_IN'
          ID 'ACTVT' FIELD gc_activity
          ID 'QCERTTYP' FIELD ls_candidate-zgtyp
          ID 'WERKS' FIELD ls_candidate-werks.
      ENDIF.
      IF sy-subrc = 0.
        ls_certificate_auth-allowed = abap_true.
      ENDIF.
      INSERT ls_certificate_auth INTO TABLE lt_certificate_auths.
    ENDIF.
    IF ls_certificate_auth-allowed = abap_true.
      APPEND ls_candidate TO lt_authorized_certificates.
    ENDIF.
  ENDLOOP.
  lt_certificates = lt_authorized_certificates.
* <<< FIN MOD <TICKET PENDIENTE>

  APPEND LINES OF lt_certificates TO et_certificates.
  ev_complete = abap_true.

  LOOP AT lt_certificates INTO DATA(ls_certificate).
    lv_cert_index = sy-tabix.
    CLEAR: lt_selection, lt_documents, lt_objectlinks, lt_files,
           lt_messages, lt_document_keys, ls_bapi_return,
           lv_foundrows, lv_incomplete, lv_link_missing.

    lv_object_key = ls_certificate-certno.
    APPEND VALUE #( dokob = gc_object_type
                    objky = lv_object_key ) TO lt_selection.

    CALL FUNCTION 'BAPI_DOCUMENT_GETLIST2'
      EXPORTING
        maxrows          = iv_maxrows
        getdocdata       = abap_true
        getobjectlinks   = abap_true
        getdocfiles      = abap_true
      IMPORTING
        return           = ls_bapi_return
        foundrows        = lv_foundrows
      TABLES
        objlinkselection = lt_selection
        documentdata     = lt_documents
        objectlinks      = lt_objectlinks
        documentfiles    = lt_files
        all_returns      = lt_messages.

* >>> INI MOD <TICKET PENDIENTE> - ZZPGARCIA - 10.12.2026
* Motivo: distinguir una consulta sin DMS de un error tecnico real.
    IF ls_bapi_return-type = 'E'
      AND ls_bapi_return-id = gc_no_docs_id
      AND ls_bapi_return-number = gc_no_docs_no
      AND lv_foundrows = 0
      AND lt_documents IS INITIAL
      AND lt_objectlinks IS INITIAL
      AND lt_files IS INITIAL.
      ls_bapi_return-type = 'I'.
    ENDIF.
* <<< FIN MOD <TICKET PENDIENTE>

    IF ls_bapi_return-type IS NOT INITIAL.
      INSERT ls_bapi_return INTO lt_messages INDEX 1.
    ENDIF.

    LOOP AT lt_messages INTO DATA(ls_message).
      IF ls_message-type IS INITIAL.
        CONTINUE.
      ENDIF.

      DATA(ls_context_message) = ls_message.
      IF ls_context_message-parameter IS INITIAL.
        ls_context_message-parameter = 'ET_CERTIFICATES'.
        ls_context_message-row = lv_cert_index.
      ENDIF.
      APPEND ls_context_message TO et_return.

      IF ls_message-type CA 'AEWX'.
        lv_incomplete = abap_true.
      ENDIF.
      IF ls_message-type CA 'AEX'.
        lv_any_error = abap_true.
        IF es_return-type <> 'E' AND es_return-type <> 'A'
          AND es_return-type <> 'X'.
          es_return = ls_context_message.
        ENDIF.
      ELSEIF ls_message-type = 'W' AND es_return-type IS INITIAL.
        es_return = ls_context_message.
      ENDIF.
    ENDLOOP.

    LOOP AT lt_objectlinks INTO DATA(ls_objectlink)
      WHERE objecttype = gc_object_type AND objectkey = lv_object_key.
      APPEND ls_objectlink TO et_objectlinks.
      INSERT VALUE #( documenttype    = ls_objectlink-documenttype
                      documentnumber  = ls_objectlink-documentnumber
                      documentpart    = ls_objectlink-documentpart
                      documentversion = ls_objectlink-documentversion )
        INTO TABLE lt_document_keys.
    ENDLOOP.

    LOOP AT lt_documents INTO DATA(ls_document).
      IF NOT line_exists( lt_document_keys[
           documenttype    = ls_document-documenttype
           documentnumber  = ls_document-documentnumber
           documentpart    = ls_document-documentpart
           documentversion = ls_document-documentversion ] ).
        lv_link_missing = abap_true.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF lv_link_missing = abap_true.
      lv_incomplete = abap_true.
      APPEND VALUE #( type = 'W'
                      parameter = 'ET_OBJECTLINKS'
                      row = lv_cert_index ) TO et_return.
    ENDIF.

    IF lv_foundrows > lines( lt_documents ).
      lv_incomplete = abap_true.
      APPEND VALUE #( type = 'W'
                      parameter = 'ET_DOCUMENTS'
                      row = lv_cert_index ) TO et_return.
    ENDIF.

    IF iv_maxrows > 0 AND lv_foundrows >= iv_maxrows.
      lv_incomplete = abap_true.
      APPEND VALUE #( type = 'W'
                      parameter = 'IV_MAXROWS'
                      row = lv_cert_index ) TO et_return.
    ENDIF.

    IF lv_incomplete = abap_true.
      CLEAR ev_complete.
      APPEND ls_certificate TO et_incomplete_certificates.
    ENDIF.

    APPEND LINES OF lt_documents TO et_documents.
    APPEND LINES OF lt_files TO et_documentfiles.
  ENDLOOP.

  IF lv_any_error = abap_true.
    IF es_return-type <> 'E' AND es_return-type <> 'A'
      AND es_return-type <> 'X'.
      es_return-type = 'E'.
      es_return-parameter = 'ET_RETURN'.
    ENDIF.
  ELSEIF ev_complete IS INITIAL.
    IF es_return-type IS INITIAL.
      es_return-type = 'W'.
      es_return-parameter = 'ET_INCOMPLETE_CERTIFICATES'.
    ENDIF.
  ELSEIF es_return-type IS INITIAL.
    es_return-type = 'S'.
  ENDIF.

ENDFUNCTION.
