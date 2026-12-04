# consulta-servicios-sepelio Specification

## Purpose

Permite a FUTURO ubicar servicios de sepelio cerrados dentro de un rango de fechas o por código
puntual, como base para el seguimiento de la encuesta de conformidad del servicio, sin tener que
buscarlos uno por uno.

## Requirements

### Requirement: Listado de servicios filtrado por fecha de cierre y código
El formulario `abm/encuestas_conf_ser_fut` SHALL mostrar en la grilla `gridEncuestasConfServ` los
servicios de sepelio devueltos por `PROC_GET_ENCUESTAS_CONF_SER_FUT` al presionar "Buscar", usando
como parámetros los valores actuales de los filtros `fechaDesde`, `fechaHasta` y
`codigoServicio`. Cada parámetro es opcional: un filtro vacío no restringe el listado por ese
campo. El filtro de fecha compara contra `SERVICIO_SEPELIO.FECHA_HORA_FIN_SERV` (fecha de cierre
del servicio), no contra la fecha de alta ni la fecha del servicio.

#### Scenario: Buscar sin filtros
- **WHEN** el usuario entra al formulario y presiona "Buscar" sin cargar ningún filtro
- **THEN** la grilla muestra todos los servicios de sepelio que tienen
  `FECHA_HORA_FIN_SERV` cargada (cerrados), sin restricción adicional

#### Scenario: Buscar por rango de fechas de cierre
- **WHEN** el usuario carga `fechaDesde` y `fechaHasta` y presiona "Buscar"
- **THEN** la grilla solo muestra servicios cuya `FECHA_HORA_FIN_SERV` cae dentro de ese rango
  (inclusive, considerando el día completo de `fechaHasta`)

#### Scenario: Buscar por código de servicio
- **WHEN** el usuario carga `codigoServicio` y presiona "Buscar"
- **THEN** la grilla muestra únicamente el servicio cuyo `SERVICIO_SEPELIO.CODIGO` coincide
  exactamente, independientemente de los filtros de fecha

### Requirement: Columnas del listado
Cada fila de `gridEncuestasConfServ` SHALL mostrar: el código de servicio
(`SERVICIO_SEPELIO.CODIGO`), el nombre del fallecido (`EXTINTOS.APELLIDO_NOMBRE` del extinto
asociado al servicio), la fecha de cierre (`SERVICIO_SEPELIO.FECHA_HORA_FIN_SERV`), la Sala y
Localidad donde se prestó el servicio, y los datos de contacto del cliente del servicio.

La columna "Sala" SHALL mostrar el nombre de la sala (`SALAS_SEPELIO.NOMBRE`, vía
`SERVICIO_SEPELIO.COD_SALA`) y, debajo en una segunda línea en texto atenuado, el nombre de la
localidad de esa sala (`LOCALIDADES.NOMBRE`, vía `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP`). La
segunda línea SHALL omitirse cuando el servicio no tiene localidad de sala cargada.

La columna "Cliente del Servicio" SHALL mostrar el nombre del cliente (`CLIENTES.NOMBRE`, vía
`SERVICIO_SEPELIO.COD_CLIENTE`) y, debajo en texto atenuado, su teléfono fijo (`CLIENTES.TELEFONO`,
con etiqueta "Tel:") y su teléfono celular (`CLIENTES.TELEFONO_MOVIL`, con etiqueta "Cel:"), cada
uno en su propia línea. Cada línea de teléfono SHALL omitirse cuando el campo correspondiente no
tiene valor cargado.

#### Scenario: Servicio con extinto asociado
- **WHEN** el servicio listado tiene un registro en `SERVICIOS_SEPELIOS_EXTINTOS` con su
  `EXTINTOS.APELLIDO_NOMBRE`
- **THEN** la columna "Fallecido" muestra ese nombre

#### Scenario: Servicio con sala y localidad cargadas
- **WHEN** el servicio listado tiene `COD_SALA` y `COD_LOCALIDAD_SALA_SEP` cargados
- **THEN** la columna "Sala" muestra el nombre de la sala en la primera línea y el nombre de la
  localidad, en texto atenuado, en la segunda línea

#### Scenario: Servicio con sala pero sin localidad
- **WHEN** el servicio listado tiene `COD_SALA` cargado pero `COD_LOCALIDAD_SALA_SEP` vacío
- **THEN** la columna "Sala" muestra únicamente el nombre de la sala, sin segunda línea

#### Scenario: Servicio con cliente y teléfono cargados
- **WHEN** el servicio listado tiene `COD_CLIENTE` cargado y el cliente tiene `TELEFONO` cargado
- **THEN** la columna "Cliente del Servicio" muestra el nombre del cliente en la primera línea y,
  en texto atenuado, "Tel: " seguido del teléfono en la segunda línea

#### Scenario: Servicio con cliente sin teléfono cargado
- **WHEN** el servicio listado tiene `COD_CLIENTE` cargado y el cliente no tiene `TELEFONO` ni
  `TELEFONO_MOVIL` cargados
- **THEN** la columna "Cliente del Servicio" muestra únicamente el nombre del cliente, sin
  líneas de teléfono

#### Scenario: Servicio con cliente con celular pero sin teléfono fijo
- **WHEN** el servicio listado tiene `COD_CLIENTE` cargado y el cliente tiene `TELEFONO_MOVIL`
  cargado pero `TELEFONO` vacío
- **THEN** la columna "Cliente del Servicio" muestra el nombre del cliente y, debajo, "Cel: "
  seguido del celular - sin omitir el dato por tener el fijo vacío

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
