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
Al presionar el botón "servicio" de una fila, el sistema SHALL abrir en una pestaña nueva el
formulario `abm/funeraria_formularios_checklist` pasando el `COD_SERVICIO_SEPELIO` de esa fila
como parámetro de querystring.

#### Scenario: Abrir un servicio desde el listado
- **WHEN** el usuario presiona el botón "servicio" de una fila de `gridEncuestasConfServ`
- **THEN** el sistema abre `/abm/funeraria_formularios_checklist?COD_SERVICIO_SEPELIO=<código>` en
  una pestaña nueva, sin llamadas a webservice previas
