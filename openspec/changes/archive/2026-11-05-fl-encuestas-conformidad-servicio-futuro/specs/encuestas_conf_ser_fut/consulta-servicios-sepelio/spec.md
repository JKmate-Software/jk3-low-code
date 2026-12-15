## Purpose

Permite a FUTURO ubicar servicios de sepelio cerrados dentro de un rango de fechas o por código
puntual, como base para el seguimiento de la encuesta de conformidad del servicio, sin tener que
buscarlos uno por uno.

## ADDED Requirements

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
asociado al servicio) y la fecha de cierre (`SERVICIO_SEPELIO.FECHA_HORA_FIN_SERV`).

#### Scenario: Servicio con extinto asociado
- **WHEN** el servicio listado tiene un registro en `SERVICIOS_SEPELIOS_EXTINTOS` con su
  `EXTINTOS.APELLIDO_NOMBRE`
- **THEN** la columna "Fallecido" muestra ese nombre

### Requirement: Apertura del servicio desde la grilla
Al presionar el botón "servicio" de una fila, el sistema SHALL abrir en una pestaña nueva el
formulario `abm/funeraria_formularios_checklist` pasando el `COD_SERVICIO_SEPELIO` de esa fila
como parámetro de querystring.

#### Scenario: Abrir un servicio desde el listado
- **WHEN** el usuario presiona el botón "servicio" de una fila de `gridEncuestasConfServ`
- **THEN** el sistema abre `/abm/funeraria_formularios_checklist?COD_SERVICIO_SEPELIO=<código>` en
  una pestaña nueva, sin llamadas a webservice previas
