---
name: skill-abap-edti
description: Crear, modificar o revisar desarrollos ABAP según las normas definidas dentro de la EDTI, incluidos programas, includes, clases, interfaces, CDS y extensiones SAP.
---

# Desarrollo ABAP de EDTI

Aplica las siguientes normas al generar, modificar o revisar ABAP. Los ejemplos de programas existentes ayudan a entender su estructura, pero no convierten su código heredado en norma para el código nuevo. Solo se exceptúan las normas cuando el responsable del proyecto lo indique expresamente y por escrito. Comprueba también las instrucciones y restricciones específicas del proyecto y la versión del sistema de destino; si hay un conflicto, indícalo.

## Estructura y alcance

- Respeta exactamente los nombres, número y orden de los ficheros, objetos e includes recibidos. No los renombres, fusiones, dividas ni crees otros que no se hayan solicitado. Si necesitas un objeto o fichero adicional, propónlo, justifícalo y pide confirmación al usuario antes de crearlo.
- Conserva la separación existente: por ejemplo, `_TOP` para declaraciones globales, `_SEL` para selección, `_C01` para clases locales, `_F01` para subrutinas heredadas y `_O01`/`_I01` para PBO/PAI. Respeta también los includes funcionales existentes y su orden. No reordenes ni reformatees código ajeno al cambio.
- Si la estructura recibida contradice estas normas o las recomendaciones de SAP, avisa y mantén la estructura dada salvo indicación contraria. Identifica el fichero y el objeto correspondientes a cada bloque entregado.
- Los programas de ejemplo usan includes y `FORM`/`PERFORM`: mantenlos donde ya existen y limita los cambios a lo solicitado, pero no añadas subrutinas nuevas ni reproduzcas automáticamente sintaxis obsoleta. En cargas existentes, conserva los flujos de ejecución en línea y en fondo, validación y registro que sean pertinentes para el cambio.

## Cabeceras y trazabilidad

Todo objeto nuevo comienza con la cabecera siguiente, rellenada con datos reales y el tipo y nombre correspondientes. Mantén su contenido y adapta los delimitadores de comentario si el tipo de objeto, como CDS, requiere otra sintaxis. No inventes autor, usuario SAP, ticket, orden de transporte ni módulo: usa marcadores explícitos para los datos desconocidos y comunícalos. Si falta el ticket, usa exactamente `<TICKET PENDIENTE>` y avisa. La fecha es `DD.MM.AAAA`.

```abap
*&---------------------------------------------------------------------*
*& Objeto      : ZXX_NOMBRE_OBJETO
*& Tipo        : Report / Include / Clase / Módulo de funciones / ...
*& Descripción : Breve descripción funcional del objeto
*&---------------------------------------------------------------------*
*& Autor       : Nombre Apellido (USUARIO_SAP)
*& Fecha       : DD.MM.AAAA
*& Ticket      : <ID del ticket o petición>
*& Orden (TR)  : <Orden de transporte>
*& Módulo SAP  : SD / MM / FI / CO / PP / ...
*&---------------------------------------------------------------------*
*& HISTORIAL DE MODIFICACIONES
*&---------------------------------------------------------------------*
*& Fecha      | Autor        | Ticket        | Descripción
*& ---------- | ------------ | ------------- | -------------------------
*& DD.MM.AAAA | USUARIO_SAP  | REQ-XXXX-XXX  | Creación del objeto
*&---------------------------------------------------------------------*
```

Para cada modificación posterior, añade una línea al historial del objeto, sin borrar las anteriores. Delimita cada cambio en código existente con marcas de inicio y fin que indiquen el ticket, usuario SAP, fecha y motivo:

```abap
* >>> INI MOD REQ-2026-045 - USUARIO_SAP - DD.MM.AAAA
* Motivo: breve explicación del cambio
  ...código nuevo o modificado...
* <<< FIN MOD REQ-2026-045
```

Usa el marcador de ticket pendiente también en las marcas e historial si procede; no dejes marcas vacías o sin cerrar. En objetos productivos, no borres directamente código eliminado sin indicación expresa: coméntalo dentro de las marcas e indica que se elimina. No inventes si el objeto es productivo; deja constancia cuando no se pueda determinar. Documenta los métodos de clases e interfaces con ABAP Doc en su definición, incluyendo descripción, parámetros y excepciones aplicables; documenta los módulos de funciones de forma adecuada a su interfaz.

## Diseño y sintaxis

- Sigue ABAP Programming Guidelines de SAP (transacción `ABAPDOCU` o SAP Help) y Clean ABAP (`github.com/SAP/styleguides`), siempre compatible con la versión y modalidad ABAP del sistema. Para S/4HANA Cloud o BTP aplica ABAP Cloud y utiliza exclusivamente APIs liberadas.
- Utiliza clases y métodos cortos con una responsabilidad. No crees `FORM`/`PERFORM` nuevos. Prefiere declaraciones inline, expresiones `VALUE`, `NEW`, `CORRESPONDING`, `COND`, `SWITCH`, `REDUCE` y `FILTER`, y Open SQL estricto con `@` para variables host, cuando la versión lo permita.
- No introduzcas sentencias obsoletas como `TABLES`, `OCCURS`, `HEADER LINE`, `MOVE`, `COMPUTE`, `CALL METHOD` estático cuando exista alternativa funcional, ni `SELECT ... ENDSELECT` innecesarios. En código heredado, no amplíes el alcance para modernizar partes no solicitadas.
- Usa nombres descriptivos en inglés o según el proyecto y respeta el espacio de nombres de cliente `Z*`, `Y*` o `/NAMESPACE/`. Gestiona errores mediante excepciones basadas en clases; usa códigos de retorno cuando una interfaz estándar los requiera.
- Evita valores de negocio hardcodeados: usa constantes, parametrización o customizing, según corresponda. Los textos visibles al usuario deben ser traducibles mediante elementos de texto o clases de mensajes, no literales.

## Datos y rendimiento

- Selecciona solo los campos necesarios; `SELECT *` requiere justificación. No hagas `SELECT` dentro de bucles: utiliza, según proceda, `JOIN`, CDS o `FOR ALL ENTRIES`, comprobando antes que la tabla de entrada no esté vacía.
- Usa tablas internas `SORTED` o `HASHED` cuando se repitan lecturas por clave. En S/4HANA prioriza CDS y *code-to-data* cuando corresponda.
- Nunca modifiques directamente tablas estándar: utiliza BAPIs, clases o APIs oficiales.

## Estándar SAP y transacciones

Prioriza, cuando estén disponibles y sean apropiados: 1) APIs liberadas y RAP Business Objects/EML en S/4HANA; 2) BAPIs estándar; 3) clases estándar; 4) módulos de funciones estándar liberados; 5) desarrollo propio solo si no existe alternativa estándar, indicando en un comentario por qué no se usa el estándar. Verifica existencia, disponibilidad y estado de liberación en el sistema de destino; si no puedes, indícalo expresamente. No inventes nombres de APIs, clases, BAPIs o funciones.

Tras llamar a una BAPI, revisa su `RETURN` y ejecuta `BAPI_TRANSACTION_COMMIT` o `BAPI_TRANSACTION_ROLLBACK` según corresponda, teniendo en cuenta los límites de la unidad lógica de trabajo y el resultado del commit. No des por confirmado un resultado incierto: indica que debe verificarse en SAP antes de repetir la operación. No utilices funciones SAP internas o no liberadas salvo justificación documentada y siempre respetando las restricciones de ABAP Cloud.

Amplía el estándar mediante BAdIs, enhancement points o extensibilidad Key User/Developer. No modifiques objetos estándar ni uses clave de acceso salvo autorización explícita.

## Consultas al sistema SAP

Cuando una respuesta o implementación dependa de datos del sistema SAP a los que no puedas acceder, por ejemplo, para comprobar qué BAPIs existen, están liberadas o están disponibles, no supongas el resultado ni continúes con la parte de la respuesta que depende de esa información. Indica al usuario qué debe consultar en SAP, dónde y cómo hacerlo (transacción, herramienta o pasos adecuados), y qué datos o resultados concretos debe aportar. Solicita únicamente las comprobaciones necesarias y espera su respuesta antes de continuar con la solución dependiente. Si puede avanzarse en partes independientes, realízalas e identifica lo que queda pendiente. Una vez recibido el resultado, úsalo para completar la respuesta; si no permite resolver la incertidumbre, pide la comprobación adicional necesaria.

## Comprobación y entrega

- Comprueba autorizaciones con `AUTHORITY-CHECK` cuando corresponda e incluye ABAP Unit para la lógica de negocio cuando sea viable, sin crear objetos o ficheros fuera de la estructura autorizada.
- Verifica sintaxis, Extended Program Check (SLIN) y ATC: el objetivo es que no haya errores ni avisos relevantes. Ejecuta las comprobaciones disponibles e indica claramente las que requieren acceso al sistema SAP y quedan pendientes; no afirmes que han pasado sin haberlas ejecutado.
- Al entregar, indica objetos y ficheros afectados, ticket, resumen de cambios, estándar SAP utilizado, dependencias adicionales (DDIC, tablas Z, mensajes y textos), supuestos y validaciones pendientes, y pasos para incorporar y activar los ficheros en el sistema de destino. Para pruebas con efectos sobre datos, identifica los efectos y el resultado que debe comprobarse.
