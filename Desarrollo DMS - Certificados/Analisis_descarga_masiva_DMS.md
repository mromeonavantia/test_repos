# Análisis: descarga masiva de DMS por material y centro

**Fecha:** 10 de diciembre de 2026  
**Objetivo:** obtener los archivos originales de los documentos DMS relacionados con una lista de materiales y centros, mediante BAPI y/o SAP GUI, con una primera solución operativa lo antes posible y que pueda repetirse.

**Actualización:** ya existe una primera interfaz RFC propia en N4D/202 que obtiene certificados, documentos y metadatos de originales. Se ha probado un caso positivo; la descarga de archivos sigue pendiente. Véase el apartado 10.

## 1. Recomendación

La opción que merece probarse primero es una **solución híbrida**:

1. Obtener los certificados de cada material y centro desde **QC55**.
2. Buscar los DMS de cada certificado con **`BAPI_DOCUMENT_GETLIST2`**, mediante su enlace de objeto.
3. Obtener los originales y probar su descarga con **`BAPI_DOCUMENT_GETDETAIL2`** y **`BAPI_DOCUMENT_CHECKOUTVIEW2`**.
4. Si la descarga mediante BAPI no funciona en el entorno, utilizar **SAP GUI Scripting y CV03N** para guardar los originales, manteniendo la búsqueda por BAPI si esta sí funciona.

La búsqueda por BAPI evita abrir cada certificado y cada lista de DMS en la interfaz. **Se ha probado en N4Q para el certificado de ejemplo y devuelve los cinco DMS que aparecen en QC55.** La descarga por BAPI todavía no está resuelta; como alternativa puede automatizarse el guardado desde CV03N con SAP GUI Scripting en un entorno donde el repositorio sea accesible.

> **Corrección de la conversación:** `BAPI_DOCUMENT_GETLIST` no ofrece en la interfaz consultada una selección por enlace de objeto, pero la versión ampliada **`BAPI_DOCUMENT_GETLIST2` sí incluye `OBJLINKSELECTION`**. Hay que comprobar su disponibilidad y comportamiento en la versión de SAP utilizada.

## 2. Lo que ya sabemos

Las capturas y la comprobación realizada permiten establecer lo siguiente:

- Se usa **SAP GUI para Windows**, desde SAP Logon.
- En QC55 se pueden consultar certificados por material y centro. Para el material **K3245A19** y centro **2230**, uno de los certificados es **100000313791**, tipo de certificado **0003**.
- Desde una fila seleccionada de QC55, el botón **Documentos (DMS)** muestra los documentos enlazados al certificado. En el ejemplo aparecen cinco documentos de clase **CER**.
- Uno de ellos es **CER / 20000001561023 / parte 000 / versión 00**. En CV03N, su pestaña **Enlaces de objetos** muestra el certificado **100000313791**. Por tanto, existe un vínculo directo entre ese documento y el certificado.
- Ese DMS tiene al menos un original ZIP. En la captura aparece la categoría de almacenamiento **DMS_C1_ST** y el usuario ha podido descargar el original desde CV03N.
- La lista de documentos está configurada en la captura con **Todas versiones**. Esto debe tenerse en cuenta al comparar cualquier extracción automatizada.
- Se ha podido consultar SAP GUI Scripting en sesiones de **N4D y N4Q**. Esto acredita que el motor es accesible en esas sesiones; debe comprobarse en el sistema y la sesión que se utilicen para la extracción.
- En el catálogo técnico consultado, QC55 utiliza la tabla estándar **`QCPR`**, que incluye material (`MATNR`), centro (`WERKS`), número de certificado (`CERTNO`) y tipo (`ZGTYP`). El usuario ha confirmado en SE16N el resultado para **K3245A19 / 2230** y el certificado del ejemplo.
- En N4Q, `BAPI_DOCUMENT_GETDETAIL2` devolvió para el DMS conocido un enlace con **`OBJECTTYPE = QCPR`** y **`OBJECTKEY = 100000313791`**.
- En N4Q, `BAPI_DOCUMENT_GETLIST2`, con ese enlace, `GETDOCDATA`, `GETOBJECTLINKS` y `GETDOCFILES` activados, devolvió **cinco DMS y cinco registros de originales**. Las cinco claves DMS coinciden con la captura de QC55.
- En SE37 de N4Q, `BAPI_DOCUMENT_GETLIST2` figura activa y accesible por RFC, pero con estado **«No liberado»**. El uso solicitado requiere justificar esa dependencia y verificar la política y el estado en el sistema de destino.
- Dos pruebas de `BAPI_DOCUMENT_CHECKOUTVIEW2` en N4Q devolvieron el error **26 172: «No se puede crear el fichero»** y no generaron archivo en el directorio temporal. Se usaron respectivamente una ruta de directorio y una ruta de fichero, con `DOCUMENTFILE`, `HOSTNAME` y las destinaciones HTTP/FTP vacíos. Esto no determina la causa ni demuestra que la BAPI no pueda funcionar con otra configuración.
- El usuario indica que en **N4D** los enlaces de descarga apuntan a **N4P**, por lo que las descargas de prueba desde N4D no son viables en esas condiciones. No se ha establecido que esta sea la causa del error observado en N4Q; no se ha probado la descarga en N4P.

**Aún no se ha comprobado:** la descarga mediante BAPI, la acción exacta de guardado en CV03N ni el número total de originales para todos los materiales. La prueba de búsqueda corresponde a un certificado y no prueba por sí sola todos los casos o versiones históricas.

## 3. Alcance que hay que precisar

El recorrido confirmado es:

```text
Material + centro → certificados de QC55 → documentos DMS → versiones → originales
```

Hay que decidir si «todos los DMS» significa únicamente los enlazados a **certificados de QC55**, o si también incluye documentos vinculados directamente al material, a lotes de inspección u otros objetos. QC55, por sí sola, no demuestra que cubra esos otros enlaces. Si forman parte del alcance, hay que identificarlos y añadirlos antes de dar la extracción por completa.

También hay que acordar si se necesitan **todas las versiones del documento DMS**, como en la captura, y si se requieren versiones históricas del contenido de cada original. Son dos conceptos distintos; no conviene limitar ninguno sin una decisión funcional.

### Obtención de certificados por material y centro

No se ha identificado una **BAPI estándar** que liste los certificados de aprovisionamiento de QC55 a partir de material y centro. Esto no demuestra que no exista alguna función disponible en la versión o en el desarrollo propio del sistema.

El usuario ha confirmado mediante SAP GUI que la consulta de `QCPR` en SE16N con `MATNR = K3245A19` y `WERKS = 2230` devuelve el certificado del ejemplo. Es conveniente comparar también `CERTNO`, `ZGTYP`, `STATUS` y el conjunto completo de resultados con QC55, teniendo en cuenta sus condiciones de selección y autorización. Si la solución exige una BAPI para esta primera etapa y no hay ninguna disponible, haría falta desarrollar y publicar una interfaz propia sobre la fuente validada; el nombre y la interfaz de esa BAPI serían propuestas, no una funcionalidad ya existente.

`BAPI_MATERIAL_GETBATCHCERT` no resuelve esta búsqueda: su interfaz solicita, además de material y centro, un lote y un cliente, y está orientada a generar un certificado PDF para el lote. No lista los certificados recibidos de QC55 ni sus DMS.

## 4. Comparación de opciones

| Opción | Cómo funciona | Ventajas | Dependencias y riesgos | Valoración para hoy |
|---|---|---|---|---|
| **Híbrida: QC55 + BAPI** | QC55 proporciona los certificados; las BAPI buscan sus DMS y, si es posible, descargan los originales. | Menos navegación por pantalla; facilita repetir y registrar la extracción. | La búsqueda está probada para un certificado en N4Q; queda resolver y validar la descarga. Acceso y autorizaciones de las BAPI. | **Opción preferente**, sujeta a resolver el acceso a los originales. |
| **Híbrida: QC55 + BAPI + CV03N** | La BAPI identifica los DMS; SAP GUI automatiza la descarga en CV03N. | Reduce parte de la navegación aunque falle la descarga por BAPI. | Siguen siendo necesarios una sesión de escritorio y un guardado automatizable. | Buena alternativa si la búsqueda BAPI funciona y el checkout no. |
| **SAP GUI Scripting completo** | Automatiza QC55 → Documentos (DMS) → CV03N → guardar cada original. | Se apoya en un recorrido que ya se ha realizado manualmente. No necesita resolver primero la búsqueda por BAPI. | Depende de la interfaz, diálogos, tiempos de respuesta y sesión SAP activa. Hay que registrar el guardado. | **Alternativa principal** si la prueba BAPI no prospera. |
| **Solo BAPI** | Una BAPI obtiene certificados; otras buscan DMS y descargan originales. | Menos dependencia de la interfaz y mejor opción para un proceso repetible. | No se ha identificado ni probado la BAPI que reproduzca la selección de certificados de QC55. La descarga también debe probarse. | Interesante, pero no comprometer la entrega de hoy a encontrar todas las piezas. |
| **Consulta de enlaces en SAP GUI + descarga** | Usar SE16N, si está autorizada, para investigar `DRAD`; utilizar BAPI o GUI para descargar. | Puede ayudar a entender la clave técnica del vínculo. | El acceso a tablas puede estar restringido; no descarga archivos por sí solo y requiere comprobar la codificación de la clave. | Útil como diagnóstico o alternativa, no imprescindible si `GETDETAIL2` proporciona el enlace. |
| **Manual** | Abrir cada certificado, cada DMS y cada original. | No requiere desarrollo. | Coste elevado, difícil control de omisiones y tiempo imprevisible para 300 materiales. | Adecuada para la muestra y casos puntuales. |

## 5. Prueba técnica recomendada: certificado → DMS

### 5.1. Obtener el enlace técnico desde un DMS conocido

En **SE37**, comprobar si está disponible `BAPI_DOCUMENT_GETDETAIL2` y probar con:

| Parámetro | Valor de prueba |
|---|---|
| `DOCUMENTTYPE` | `CER` |
| `DOCUMENTNUMBER` | `20000001561023` |
| `DOCUMENTPART` | `000` |
| `DOCUMENTVERSION` | `00` |
| `GETOBJECTLINKS` | `X` |
| `GETDOCFILES` | `X`, para consultar también los originales cuando corresponda |

Revisar el resultado **`RETURN`**, la tabla **`OBJECTLINKS`** y la tabla **`DOCUMENTFILES`**. En la prueba realizada en N4Q, `OBJECTLINKS` devolvió una entrada con **`OBJECTTYPE = QCPR`** y **`OBJECTKEY = 100000313791`**. Para otros casos debe respetarse el formato interno que devuelva SAP, sin construir la clave por suposición.

`GETDOCFILES` se describe para originales de tipos de documento KPro; debe comprobarse el comportamiento real con `DMS_C1_ST`. Además, el parámetro `GETACTIVEFILES` puede afectar a qué originales o versiones de contenido se devuelven: hay que revisar su valor y documentación en el sistema frente al alcance acordado.

Si no se obtiene el enlace por esta vía, y existe autorización, se puede consultar **`DRAD`** en SE16N para el DMS conocido y revisar `DOKOB` y `OBJKY`. Esta es una alternativa de diagnóstico desde SAP GUI, no una BAPI.

### 5.2. Buscar los documentos desde el certificado

En **SE37**, comprobar `BAPI_DOCUMENT_GETLIST2`. Su tabla de entrada **`OBJLINKSELECTION`** utiliza la estructura `SELDRAD`, con estos campos:

| Campo | Qué introducir |
|---|---|
| `DOKOB` | Tipo técnico de objeto devuelto en el paso anterior. |
| `OBJKY` | Clave técnica exacta del certificado devuelta en el paso anterior. |

Solicitar los enlaces y, si procede, los originales con los indicadores disponibles (`GETOBJECTLINKS` y `GETDOCFILES`). Revisar `RETURN`, `ALL_RETURNS`, `FOUNDROWS` y las tablas resultantes. En N4Q la prueba usó `GETDOCDATA`, `GETOBJECTLINKS` y `GETDOCFILES` con valor `X`, `MAXROWS = 50` y las opciones `LATEST` y `LATESTRELEASED` vacías. El resultado fue `FOUNDROWS = 5`, cinco documentos y cinco registros de originales. Una segunda prueba con `MAXROWS = 0` devolvió también los cinco documentos; esto no demuestra por sí solo el comportamiento para un volumen mayor. La estructura de selección mostraba también `OBJKY_LONG`, que quedó vacío en esta prueba.

**Resultado contrastado:** para el certificado **100000313791**, los cinco DMS y sus claves coinciden con los observados en QC55. Todos los documentos del ejemplo tienen versión `00`, por lo que esta prueba no demuestra cómo se tratan versiones históricas. Queda comprobar la selección con más de un certificado y la correspondencia entre certificado y DMS; no asumir que varias entradas se combinan de una forma concreta sin probarlo.

### 5.3. Probar la descarga de un original

Con un DMS y un original identificados, evaluar **`BAPI_DOCUMENT_CHECKOUTVIEW2`** para descargarlo para visualización. Es imprescindible confirmar:

- Si el archivo llega realmente al destino requerido y se puede abrir como ZIP válido.
- Cómo se comportan `ORIGINALPATH`, el equipo de destino y las conexiones HTTP/FTP en este sistema y en el contexto de ejecución elegido.
- Si funciona desde la sesión de usuario y, si se pretende ejecución desatendida, desde ese contexto concreto.
- Cómo se detecta y registra un error de autorización, repositorio, destino o transferencia.

Que una BAPI devuelva la **lista de originales** no demuestra por sí solo que haya descargado sus bytes. Si el ZIP ya descargado manualmente está disponible, puede compararse tamaño y, cuando corresponda, huella del archivo.

**Pruebas realizadas:** en N4Q, dos intentos con el DMS `CER / 20000001561023 / 000 / 00` y un destino temporal local devolvieron `RETURN` tipo `E`, ID `26`, número `172` («No se puede crear el fichero»); no apareció ningún archivo. En ambas pruebas se dejaron vacíos `DOCUMENTFILE`, `HOSTNAME`, `PF_HTTP_DEST` y `PF_FTP_DEST`; una utilizó un directorio como `ORIGINALPATH` y la otra un nombre de fichero completo. Hay que revisar esos parámetros y el acceso al repositorio en un entorno apropiado. El aviso del usuario sobre enlaces de N4D hacia N4P no permite atribuir automáticamente el error observado en N4Q a esa misma causa.

## 6. Alternativa: automatización de SAP GUI

Si la prueba anterior no está resuelta a tiempo, automatizar el recorrido confirmado:

1. Agrupar la entrada por centro y consultar los materiales en QC55; usar selección múltiple si la pantalla lo permite. Mantener los pares material-centro solicitados, evitando combinaciones no previstas.
2. Recorrer los certificados devueltos, abrir **Documentos (DMS)** y registrar la clase, número, parte y versión de cada documento.
3. Abrir cada documento en CV03N, enumerar todos los originales comprendidos en el alcance y guardarlos.
4. Continuar ante errores controlados y registrar el resultado para poder reintentar.

La acción exacta de guardado todavía debe **grabarse y probarse**. Puede utilizarse **Alt+F12 → Grabación y reproducción de scripts** para registrar un caso completo desde QC55 hasta guardar un original. Hay que comprobar también cómo se comportan los diálogos de guardado y las listas al desplazarse; el script debe esperar a SAP y no depender únicamente de coordenadas o pausas fijas.

Antes de desarrollar todo el recorrido, conviene probar si la pantalla permite seleccionar varios certificados o varios DMS y operar en bloque, manteniendo la relación con cada certificado. Las capturas solo demuestran la selección de un certificado, por lo que esa posibilidad no está confirmada.

## 7. Salida y control de integridad

Una estructura posible es:

```text
salida/
  2230/
    K3245A19/
      100000313791/
        CER_20000001561023_000_00/
          <nombre-original>.zip
```

El registro CSV o Excel debe incluir, al menos: sistema y mandante, material, centro, certificado y su tipo, clase/número/parte/versión DMS, identificador o nombre del original, ruta de salida, resultado y detalle del error. Registrar también los casos **sin DMS**, **sin originales** o **sin autorización**, para distinguirlos de un elemento no procesado.

Un mismo DMS u original puede estar relacionado con más de un certificado. Aunque se eviten transferencias duplicadas, conservar todas las relaciones en el registro y asegurar que los nombres no sobrescriban archivos distintos. La ejecución debe permitir reintentar fallos y comprobar que los archivos guardados son completos. Los ZIP se conservan como originales descargados.

## 8. Plan para hoy

1. **Búsqueda BAPI:** la prueba de los pasos 5.1 y 5.2 ya devuelve los cinco documentos esperados para el ejemplo en N4Q. Ampliarla a otros certificados y versiones.
2. **Descarga:** revisar el error de `CHECKOUTVIEW2` y probar el guardado en un entorno con repositorio accesible. Tener en cuenta que el usuario indica que los enlaces de N4D apuntan a N4P. Si la descarga por BAPI no se resuelve, probar el guardado desde CV03N mediante SAP GUI.
3. **Piloto completo:** recorrer el certificado de ejemplo y conciliar documentos, versiones y originales con el registro de salida. Incluir un caso con varios originales si existe.
4. **Ejecución por lotes:** estimar la duración usando el tiempo y volumen medidos en el piloto, procesar los materiales por grupos y revisar errores antes de finalizar.

El tiempo total depende del número real y tamaño de los originales, la red y los errores. Sin medir el piloto no se puede garantizar que toda la transferencia termine hoy, aunque la solución pueda quedar preparada hoy.

## 9. Referencias

Las siguientes páginas son un **catálogo técnico de terceros**, no documentación oficial de SAP; la interfaz y la documentación de **SE37 en el sistema objetivo** prevalecen:

- [`BAPI_DOCUMENT_GETDETAIL2`](https://www.sapdatasheet.org/abap/func/bapi_document_getdetail2.html)
- [`BAPI_DOCUMENT_GETLIST2`](https://www.sapdatasheet.org/abap/func/bapi_document_getlist2.html)
- [Estructura `SELDRAD` para la selección por enlace de objeto](https://www.sapdatasheet.org/abap/tabl/seldrad.html)
- [`BAPI_DOCUMENT_CHECKOUTVIEW2`](https://www.sapdatasheet.org/abap/func/bapi_document_checkoutview2.html)
- [Tabla `DRAD`: enlaces documento-objeto](https://www.sapdatasheet.org/abap/tabl/drad.html)
- [Tabla `QCPR`: certificados de calidad en aprovisionamiento](https://www.sapdatasheet.org/abap/tabl/qcpr.html)
- [`BAPI_MATERIAL_GETBATCHCERT`: generación de certificado de lote en PDF](https://www.sapdatasheet.org/abap/func/bapi_material_getbatchcert.html)
- [QC55: lista de trabajo de certificados de aprovisionamiento](https://www.sapdatasheet.org/abap/tran/qc55.html)

## 10. Primera versión implementada y probada en N4D

El módulo de funciones RFC `Z_BAPI_QCPR_DMS_GET` está activo en N4D/202, en el grupo `ZFG_PP_CERT_DMS` y el paquete `ZPP_CERT_DMS`. La orden de transporte es `N4DK934048`, sin liberar. Su fuente se encuentra en `Z_BAPI_QCPR_DMS_GET.abap`. Es una interfaz RFC propia: no se ha registrado como BAPI formal en BOR.

Para cada pareja material y centro, el módulo lee certificados de `QCPR` y llama a `BAPI_DOCUMENT_GETLIST2` por cada certificado. Devuelve los certificados, los documentos, sus enlaces, metadatos de originales y mensajes. `ET_OBJECTLINKS` vincula cada documento con su certificado; la clave de documento también relaciona `ET_DOCUMENTS` y `ET_DOCUMENTFILES`.

En SE37, para `IV_MATERIAL = 137618270`, `IV_PLANT = 2243` y `IV_MAXROWS = 0` o `50`, se obtuvieron:

- Cinco certificados, incluido `100000277404`.
- Un documento `CER / 20000001109395 / 000 / 00`, enlazado a ese certificado, y metadatos de un original.
- Cuatro mensajes informativos `26/082` para los certificados sin documentos; `EV_COMPLETE = X` y `ES_RETURN-TYPE = S`.

En este ejemplo se debe introducir `137618270` sin añadir ceros. El valor debe corresponder al formato interno de material configurado en el sistema; no debe suponerse un relleno de ceros universal. También se probó `K3245A19 / 2230` en N4D: dos certificados y ningún DMS. El certificado `100000313791` y sus cinco DMS se observaron en N4Q; no se deben extrapolar a N4D.

La sintaxis SAP y ATC se ejecutaron en N4D, con cero hallazgos ATC. No se pudo ejecutar SLIN porque el usuario carece de autorización para esa transacción. El módulo aplica controles relacionados con QC55, pero la selección todavía no reproduce el filtrado de movimientos anulados ni la comprobación de documentos de material inexistentes. `EV_COMPLETE = X` no demuestra por sí solo equivalencia completa con QC55 ni disponibilidad de los originales. Hay que contrastar autorizaciones y alcance funcional, incluyendo versiones, con los responsables.

`BAPI_DOCUMENT_GETLIST2` apareció como **no liberada** en N4Q; su utilización expresa requiere verificar su estado y la política aplicable en cada sistema. El módulo propio devuelve metadatos, **no descarga archivos**. La descarga y el acceso al repositorio siguen pendientes; el usuario ha indicado que los enlaces de N4D apuntan a N4P, por lo que no se han probado descargas desde N4D. No se ha desplegado en N4P.

**Revisión en N4D/202:** en SE37, `BAPI_DOCUMENT_CHECKOUTVIEW2` figura activa y **no liberada**. Su interfaz incluye `DOCUMENTFILE` como estructura `BAPI_DOC_FILES2`, `ORIGINALPATH`, `HOSTNAME` y las destinaciones HTTP/FTP; la tabla `DOCUMENTFILES` describe los originales descargados. Esto no demuestra que la descarga funcione ni autoriza su uso: hay que verificar la política aplicable y probar la alternativa elegida en el sistema donde el repositorio sea accesible.

El código local recibe un par material-centro por llamada y no contiene una lista fija de materiales. Las pruebas documentadas no permiten asegurar que cubra todos los pares, originales o versiones: entre otras limitaciones, se excluyen certificados sin autorización y la selección no reproduce completamente QC55. `EV_COMPLETE` no comprueba que se hayan identificado todos los originales. Para la siguiente etapa se puede tomar como hipótesis que la identificación devuelta es correcta, manteniendo esas limitaciones visibles.

## 11. Propuesta para la ejecución y descarga

El usuario ha autorizado un informe ABAP nuevo, `ZPP_CERT_DMS_MASIVO`, y su fichero, en una tarea distinta de `N4DK934048`. El informe se ejecutaría en SAP GUI y tendría como destino una carpeta elegida en el PC; esta última es una hipótesis pendiente de confirmar.

- Leer un CSV con una pareja material-centro por fila, conservando cada pareja y el formato interno de material exigido por el módulo existente. Rechazar filas inválidas con un mensaje que indique su posición.
- Invocar `Z_BAPI_QCPR_DMS_GET` para cada pareja, conservar la relación material-centro-certificado-DMS-original y no tratar consultas incompletas como completas. Registrar también certificados sin DMS, DMS sin originales y errores.
- Intentar descargar cada original identificado mediante el mecanismo que se valide para el sistema y el repositorio. El método de transferencia y los parámetros adecuados siguen pendientes; no se presupone que `BAPI_DOCUMENT_CHECKOUTVIEW2` pueda utilizarse ni que sus rutas se resuelvan en el PC.
- Evitar sobrescrituras y conservar todas las relaciones cuando un mismo original aparezca en varias parejas. Presentar un resultado por original, con su ruta o el error recibido, y permitir identificar los fallos que deban repetirse.
- Probar primero con un único DMS en N4D/202. El usuario indica que el repositorio no es accesible desde ese entorno: un error de acceso esperado puede validar el tratamiento de errores, pero no acredita la descarga ni la integridad del archivo. Solo se dará por descargado un original cuando se compruebe el fichero en el destino.

El usuario confirma que la política del proyecto permite utilizar `BAPI_DOCUMENT_CHECKOUTVIEW2` en ABAP clásico pese a su estado «No liberado». La dependencia debe quedar documentada. Siguen pendientes de validar el formato de entrada, autorizaciones, tratamiento de versiones y comportamiento con varios originales. La solución completa deberá probarse después en un entorno que permita acceder al repositorio.

En N4D/202 se repitió la consulta del par `137618270 / 2243`: cinco certificados, un DMS y un original. En SE11 se comprobó que `BAPI_DOC_FILES2_KEYS` incorpora `BAPI_DOC_FILES2`, con campos como `APPLICATION_ID`, `FILE_ID`, `ORIGINALTYPE`, `STORAGECATEGORY`, `WSAPPLICATION` y `DOCFILE`. En el caso examinado, `DOCFILE` contiene una ruta histórica de otro usuario; no debe utilizarse directamente como ruta de salida.

Se ejecutó una prueba acotada de `BAPI_DOCUMENT_CHECKOUTVIEW2` para `CER / 20000001109395 / 000 / 00`, rellenando `DOCUMENTFILE` con el identificador y metadatos del original y proporcionando una carpeta temporal nueva como `ORIGINALPATH`. `RETURN` devolvió tipo `E`, `26/172`, «No se puede crear el fichero», y la carpeta quedó vacía. No se ha determinado si el fallo es de ruta, contexto de ejecución, repositorio u otra causa; no acredita una descarga. El usuario acepta un error esperado como resultado de la prueba en N4D, sin que eso equivalga a recuperar el archivo.

## 12. Informe implementado en N4D/202

El informe `ZPP_CERT_DMS_MASIVO` está en el paquete `ZPP_CERT_DMS`, dentro de la tarea **N4DK934061** de la orden **N4DK934048**. La tarea y la orden permanecen sin liberar. Su fuente local es `ZPP_CERT_DMS_MASIVO.abap`. El ticket, el nombre completo del autor y el módulo SAP siguen pendientes.

### Uso

1. Preparar un CSV UTF-8 **sin cabecera**, con un par por línea y dos campos sin comillas separados por `;`. Introducir el material en el formato interno del sistema, sin añadir ceros por suposición. Ejemplo de prueba en N4D:

   ```text
   137618270;2243
   K3245A19;2230
   ```

2. Ejecutar `ZPP_CERT_DMS_MASIVO` en SAP GUI para Windows, indicar el CSV y una carpeta existente del PC. El proceso se ejecuta en diálogo; no se ha preparado para fondo.
3. Se crea una carpeta exclusiva `DMS_<fecha>_<hora>` y una subcarpeta numerada por intento. El informe no reutiliza carpetas existentes ni sobrescribe archivos. Se registra cada relación procesada; una pareja repetida puede provocar otro intento del mismo original en una carpeta distinta.
4. El fichero `resultados.csv` contiene el sistema, mandante, fila de entrada, pareja, certificado y tipo, clave DMS, identificadores del original, ruta, estado, indicadores de consulta parcial y mensajes, incluidos los parámetros y filas técnicos. Los mismos resultados se muestran en un ALV. Si el CSV de entrada o la carpeta de salida no se pueden abrir, el error se muestra en el ALV y no se genera un registro en disco.

Al abrir el CSV con Excel, importar los identificadores como texto para preservar ceros y números largos.

La BAPI de checkout está activa pero no liberada en N4D; el usuario confirma que la política del proyecto permite su uso en ABAP clásico. La consulta y el checkout son para lectura/visualización; el informe no ejecuta `COMMIT` ni `ROLLBACK`. Los textos de selección y los símbolos de texto están mantenidos en español en SAP. La política y disponibilidad de las APIs, las autorizaciones y los textos deben revisarse al transportar a otro sistema.

### Comprobaciones y límites

- La sintaxis SAP y ATC se han ejecutado en N4D para el informe; ATC no mostró hallazgos. SLIN no pudo ejecutarse porque el usuario carece de autorización.
- La prueba con dos parejas, una pareja repetida y una fila inválida generó 23 registros: la fila incorrecta se señaló, el segundo par se procesó y los dos intentos del original conocido se registraron por separado con `26/172`. No se creó ningún PDF en la carpeta de prueba. Se verificó que el CSV conserva también los parámetros y filas de los mensajes técnicos.
- La presencia del fichero en la ruta esperada es una condición para marcar una descarga como encontrada; **la presencia no verifica su integridad**. Aún debe demostrarse una descarga real en un entorno con acceso al repositorio, confirmar su ubicación y comparar el archivo con el original. El error `26/172` no permite identificar por sí solo la causa.
- La extracción asume que la interfaz existente devuelve los originales comprendidos en el alcance. No se ha probado la cobertura total de QC55, autorizaciones, versiones, originales múltiples, volumen ni comportamiento cuando un mismo DMS está enlazado a varios certificados. Conviene validar esos casos antes de una ejecución masiva.
