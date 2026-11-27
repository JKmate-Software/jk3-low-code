# Spec Delta

## MODIFIED Requirements

### Requirement: Apertura del servicio desde la grilla
Al presionar el botón "servicio" de una fila de `gridEncuestasConfServ`, el sistema SHALL abrir en
una pestaña nueva `abm/formulario_servicio_sepelios` con la encuesta de conformidad de ese servicio,
resuelta por `PROC_GET_ENCUESTA_CONF_SERV_SEP`, en lugar de `abm/funeraria_formularios_checklist`.
Antes de abrirla SHALL dejar en sesión `SERVICIO_SELECCIONADO`, `PCOD_SERVICIO_SEPELIO`,
`PCOD_EXTINTO`, `CODIGO`, `NOMBRE_CLI` y `NOMBRE_EXT` con los datos de la fila.

#### Scenario: Abrir un servicio desde el listado
- **WHEN** el usuario presiona el botón "servicio" de una fila de `gridEncuestasConfServ` y
  `PROC_GET_ENCUESTA_CONF_SERV_SEP` devuelve `RESULTADO = 1`
- **THEN** el sistema abre en una pestaña nueva
  `/abm/formulario_servicio_sepelios?macro=<MACRO>&COD_SERVICIO_SEPELIO=<COD_SERVICIO_SEPELIO>&COD_FORMULARIO=<COD_FORMULARIO>&COD_FORM_HIST_SERV_SEP=<COD_FORM_HIST_SERV_SEP>&DESCRIPCION=<DESCRIPCION>&INCLUIR_SERVICIOS_SEPELIOS=<INCLUIR_SERVICIOS_SEPELIOS>&ORIGEN=encuestasConfSerFut`
  con los valores que devolvió el SP

#### Scenario: Error al resolver la encuesta
- **WHEN** `PROC_GET_ENCUESTA_CONF_SERV_SEP` devuelve `RESULTADO = 0` o la llamada al webservice falla
- **THEN** el sistema muestra `MENSAJE_ERROR` (o el detalle del error) con `BSAlert` y no deja abierta
  ninguna pestaña nueva

## ADDED Requirements

### Requirement: Formulario de encuesta configurable por cliente
La plantilla de formulario que se abre como encuesta de conformidad SHALL salir de
`CONFIGURACION_GENERAL` macro `ENCCONFSEP` (`VALOR_ENTERO` = `FORMULARIO_TEMA_ITEMS_CONFIG.COD_FORMULARIO`),
nunca de un valor fijo en el JS ni en el SP.

#### Scenario: Cambiar la plantilla configurada
- **WHEN** se cambia `VALOR_ENTERO` de `ENCCONFSEP` a otro `COD_FORMULARIO` existente
- **THEN** el botón "servicio" abre esa otra plantilla, sin cambios de código

#### Scenario: Configuración vacía
- **WHEN** `ENCCONFSEP` no existe o tiene `VALOR_ENTERO` nulo
- **THEN** `PROC_GET_ENCUESTA_CONF_SERV_SEP` devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que indica
  configurar "Formulario encuesta conformidad servicio" en Configuración general, y no crea nada

#### Scenario: Configuración apunta a una plantilla inexistente
- **WHEN** `VALOR_ENTERO` de `ENCCONFSEP` no corresponde a ninguna fila de `FORMULARIO_TEMA_ITEMS_CONFIG`
- **THEN** `PROC_GET_ENCUESTA_CONF_SERV_SEP` devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que nombra el
  código configurado, y no crea nada

### Requirement: Una sola encuesta por servicio
`PROC_GET_ENCUESTA_CONF_SERV_SEP` SHALL devolver la encuesta ya existente del servicio para la
plantilla configurada (fila de `FORMULARIOS_SERV_SEPEL` con `COD_FORM_HIST_SERV_SEP` cargado). Si no
existe, SHALL crearla vía `PROC_INS_FORMULARIO_SERV_SEPEL` y devolver la nueva, de modo que abrir la
encuesta varias veces no genere instancias adicionales.

#### Scenario: Servicio sin encuesta
- **WHEN** el servicio no tiene ninguna fila en `FORMULARIOS_SERV_SEPEL` para la plantilla configurada
- **THEN** el SP crea una (`ORDEN = 1`) con su `FORMULARIOS_HIST_SERV_SEP`, devuelve su
  `COD_FORM_HIST_SERV_SEP` con `ES_NUEVA = 1`, y la encuesta se abre sin respuestas cargadas

#### Scenario: Servicio con la encuesta ya cargada
- **WHEN** el servicio ya tiene una fila en `FORMULARIOS_SERV_SEPEL` para la plantilla configurada
- **THEN** el SP devuelve ese `COD_FORM_HIST_SERV_SEP` con `ES_NUEVA = 0`, no inserta filas, y la
  encuesta se abre con las respuestas guardadas

#### Scenario: Servicio con varias encuestas de la misma plantilla
- **WHEN** el servicio tiene más de una fila en `FORMULARIOS_SERV_SEPEL` para la plantilla configurada
  (agregadas desde `abm/funeraria_formularios_checklist`)
- **THEN** el SP devuelve la de mayor `ORDEN` (la más reciente) y no inserta filas

#### Scenario: Servicio inexistente
- **WHEN** `P_COD_SERVICIO_SEPELIO` es nulo o no existe en `SERVICIO_SEPELIO`
- **THEN** el SP devuelve `RESULTADO = 0` con `MENSAJE_ERROR` y no crea nada
