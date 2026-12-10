---
name: skill-fiori-edti
description: Crear, modificar o revisar aplicaciones SAP Fiori de EDTI, incluidas interfaces SAPUI5, Fiori elements y servicios ABAP RAP y CDS.
---

# Desarrollo SAP Fiori de EDTI

Aplica estas instrucciones al diseñar, desarrollar o revisar aplicaciones SAP Fiori y sus servicios. Comprueba la versión de SAPUI5, el producto y edición SAP, el modelo de programación, las capacidades de OData, las restricciones del proyecto y los dispositivos de destino. Aplica las guías vigentes de SAP compatibles con ese entorno. Las normas de trazabilidad ABAP solo se exceptúan por indicación expresa y escrita del responsable del proyecto.

## Diseño y experiencia

- Sigue las SAP Fiori Design Guidelines para el tipo de aplicación, los patrones y controles utilizados. Diseña en torno a las tareas y roles reales, con navegación coherente, información relevante y acciones claras. Usa patrones y controles estándar antes de crear componentes propios.
- Elige Fiori elements cuando sus patrones y extensiones soportadas cubran los requisitos; usa SAPUI5 freestyle cuando se necesite una experiencia no cubierta. Justifica la elección según las capacidades y versiones disponibles, sin imponer una tecnología incompatible con el proyecto.
- Adapta la interfaz a los dispositivos y tamaños de pantalla requeridos. Usa controles y layouts responsivos, contenido legible, estados vacíos, carga y errores útiles. Evita depender solo del color para transmitir estados.
- Incluye accesibilidad: etiquetas y nombres accesibles, navegación completa por teclado, foco visible, orden lógico y compatibilidad con tecnologías de asistencia. Utiliza los controles, temas y mecanismos de accesibilidad de SAPUI5 y verifica los requisitos aplicables al proyecto.
- Externaliza textos en recursos i18n; usa formato localizado para fechas, números y monedas. Evita textos, colores o medidas rígidos cuando dificulten traducción, tematización o adaptación.

## Implementación Fiori y SAPUI5

- Respeta la arquitectura, nombres y estructura recibidos. No renombres, fusiones, dividas o crees ficheros u objetos no solicitados; si necesitas uno adicional, propónlo, justifícalo y pide confirmación antes de crearlo. Limita los cambios al alcance pedido y señala cada fichero y objeto en la entrega.
- Para Fiori elements, utiliza anotaciones y puntos de extensión documentados y compatibles con la versión. No modifiques los componentes internos del framework. En freestyle, separa vistas, controladores, modelos y lógica según las convenciones del proyecto; usa APIs públicas, data binding y mecanismos de navegación soportados.
- Configura manifiesto, modelos, rutas y destinos conforme al entorno existente; no inventes servicios, rutas, roles ni parámetros. Protege datos y operaciones en el backend: el ocultamiento en la interfaz no sustituye las autorizaciones. Trata errores de OData y mensajes de negocio sin exponer datos sensibles.
- Minimiza las peticiones y los datos transferidos; usa filtros, paginación y carga diferida cuando proceda y estén soportados. Mantén compatibilidad con el protocolo OData y la versión real del servicio.

## Servicios ABAP, RAP y CDS

- Usa RAP, CDS, anotaciones, definiciones y bindings de servicio cuando correspondan al entorno y a la arquitectura del proyecto. Comprueba versiones, APIs liberadas, permisos y disponibilidad; en ABAP Cloud usa exclusivamente APIs liberadas. No inventes objetos SAP. Evita modificar directamente tablas estándar; usa interfaces oficiales apropiadas y respeta los límites de la unidad lógica de trabajo, especialmente en RAP.
- Aplica las restricciones de estructura, autoría e historial siguientes a todos los objetos ABAP nuevos y modificados, incluidos CDS, behavior definitions e implementations, clases, metadata extensions, service definitions y bindings cuando el formato admita comentarios. Adapta los delimitadores de comentario a cada lenguaje sin invalidar su sintaxis. Si un formato no admite comentarios, indica la limitación y solicita al usuario el mecanismo de trazabilidad autorizado; no introduzcas comentarios inválidos ni crees ficheros adicionales sin confirmación.

### Cabecera obligatoria y autoría

Todo objeto nuevo comienza con la cabecera siguiente, con su tipo y nombre correctos. No inventes autor, usuario SAP, ticket, orden de transporte ni módulo: usa marcadores explícitos para los datos desconocidos y comunícalos. Si falta el ticket, usa exactamente `<TICKET PENDIENTE>` y avisa. La fecha es `DD.MM.AAAA`.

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

### Modificaciones

Para cada modificación posterior añade una línea al historial sin borrar las anteriores. Delimita cada cambio en código existente con marcas de inicio y fin que indiquen ticket, usuario SAP, fecha y motivo, adaptando la sintaxis de comentarios al objeto:

```abap
* >>> INI MOD REQ-2026-045 - USUARIO_SAP - DD.MM.AAAA
* Motivo: breve explicación del cambio
  ...código nuevo o modificado...
* <<< FIN MOD REQ-2026-045
```

Usa `<TICKET PENDIENTE>` también en marcas e historial si procede. No dejes marcas vacías o sin cerrar. En objetos productivos no borres directamente código eliminado sin indicación expresa: coméntalo dentro de las marcas e indica que se elimina. No inventes si el objeto es productivo; deja constancia si no se puede determinar. Documenta los métodos de clases e interfaces con ABAP Doc en su definición, con descripción, parámetros y excepciones aplicables.

## Datos del sistema desconocidos

Si la respuesta o implementación depende de datos SAP inaccesibles —por ejemplo versiones, metadatos OData, anotaciones, servicios, BAPIs, autorizaciones o estado de liberación—, indica al usuario qué consultar, dónde y cómo hacerlo, y qué resultado concreto debe aportar. Espera el resultado antes de continuar con la parte dependiente; puedes avanzar en tareas independientes. Si el resultado no resuelve la incertidumbre, solicita la comprobación adicional necesaria.

## Validación y entrega

- Ejecuta las comprobaciones disponibles para la aplicación y el backend: pruebas de lógica e integración apropiadas, accesibilidad y teclado, adaptación a dispositivos, traducciones, navegación, autorizaciones y tratamiento de errores. Comprueba sintaxis, SLIN y ATC para ABAP cuando estén disponibles; incluye ABAP Unit cuando sea viable. Indica qué pruebas no se pudieron ejecutar y no afirmes que han pasado sin evidencia.
- Entrega los ficheros y objetos afectados, ticket, resumen, tecnologías y versiones, servicios y objetos estándar utilizados, dependencias, supuestos y validaciones pendientes. Describe los pasos pertinentes para activar y desplegar la aplicación y servicios en el entorno de destino, incluidas configuraciones y roles necesarios. Señala los efectos sobre datos de cualquier prueba.

## Referencias oficiales

- [SAP Fiori Design Guidelines](https://www.sap.com/design-system/fiori-design-web/): patrones, componentes y experiencia de usuario; consulta la guía aplicable a la versión de destino.
- [SAPUI5 SDK y Demo Kit](https://ui5.sap.com/): documentación de controles, APIs, modelos y desarrollo de aplicaciones.
- [SAPUI5 Accessibility Guide](https://ui5.sap.com/test-resources/sap/m/demokit/accessibilityGuide/webapp/index.html): accesibilidad en aplicaciones SAPUI5.
- [SAP Help: ABAP RESTful Application Programming Model](https://help.sap.com/docs/abap-cloud/abap-rap/abap-restful-application-programming-model): RAP y sus capacidades por versión.
