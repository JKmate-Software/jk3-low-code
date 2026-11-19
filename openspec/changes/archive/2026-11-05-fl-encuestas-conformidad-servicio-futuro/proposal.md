**Tarea JKmate:** #6665 -- Desarrollar formulario "Encuestas Conformidad Servicio Futuro"

## Why

El cliente FUTURO necesita ubicar servicios de sepelio cerrados dentro de un rango de fechas (o
por código puntual) para hacer seguimiento de la encuesta "Conformidad del Servicio" (agregada en
`fl-encuesta-conformidad-servicio-sepelio` al motor de checklists dinámicos de
`formulario_servicio_sepelios`). Hoy no existe ninguna pantalla de consulta para esto: cada
servicio hay que ubicarlo uno por uno.

## What Changes

- Nuevo formulario Low-Code `abm/encuestas_conf_ser_fut` ("Encuestas Conformidad Servicio
  Futuro"), con 3 filtros (fecha desde, fecha hasta, código de servicio) y una grilla de
  resultados debajo con: botón "servicio" (abre el servicio de sepelio correspondiente), código de
  servicio, fallecido y fecha de cierre.
- El listado trae **todos** los servicios de sepelio que matchean los filtros, sin condición
  sobre el estado de la encuesta todavía -- confirmado explícitamente con el desarrollador
  (tarea #6665): se deja para un change posterior agregar esa condición.
- Nuevo stored procedure de solo lectura `PROC_GET_ENCUESTAS_CONF_SER_FUT` (31 caracteres, dentro
  del límite de 31 de Firebird 3), con parámetros opcionales `P_FECHA_DESDE`/`P_FECHA_HASTA`
  (filtran por `SERVICIO_SEPELIO.FECHA_HORA_FIN_SERV`, la fecha de cierre) y
  `P_CODIGO_SERVICIO_SEPELIO` (filtra por `SERVICIO_SEPELIO.CODIGO`), expuesto como webservice
  homónimo.
- El botón "servicio" abre `/abm/funeraria_formularios_checklist?COD_SERVICIO_SEPELIO=<código>`
  en una pestaña nueva (decisión revisada durante la implementación, confirmada con el
  desarrollador -- ver `design.md`). No reutiliza el flujo de
  `1125813940-funeraria_calendario_cierre` (`Get_Serv_Sep_Fecha` + sesión `FILTRO_SS` +
  `/abm/consulta_serv_sepelio`) como se planteaba originalmente: ese webservice quedó linkeado al
  formulario pero sin uso.

## Capabilities

### New Capabilities
- `encuestas_conf_ser_fut/consulta-servicios-sepelio`: nuevo formulario de consulta que lista
  servicios de sepelio cerrados filtrando por fecha y código de servicio, como base para el
  seguimiento de la encuesta de conformidad del servicio.

### Modified Capabilities
(ninguna -- no se toca `funeraria_calendario_cierre` ni `formulario_servicio_sepelios`; el
webservice `Get_Serv_Sep_Fecha` se reutiliza/linkea tal cual, sin cambios)

## Impact

- **Formulario/código afectado**: nuevo formulario `abm/encuestas_conf_ser_fut` (codProceso a
  asignar por `crear_formulario`). Ningún formulario existente cambia de estructura.
- **Tools MCP**: `crear_formulario`, `crear_control` (2 DATEPICKER fecha desde/hasta, 1 input de
  código de servicio, 1 botón "Buscar", 1 SELGRID de resultados con su columna botón "servicio"),
  `crear_evento_formulario`/`crear_evento_control` (buscar, abrir servicio),
  `crear_webservice_desde_procedure` (nuevo `PROC_GET_ENCUESTAS_CONF_SER_FUT`),
  `linkear_webservice_formulario` (el nuevo webservice + `Get_Serv_Sep_Fecha` ya existente).
- **Cambios de BD**: 1 `CREATE PROCEDURE` nuevo (`PROC_GET_ENCUESTAS_CONF_SER_FUT`), sin tocar
  ningún objeto existente. SQL completo en
  `db-scripts/encuestas_conf_ser_fut/pendientes/`, pendiente de confirmación del desarrollador
  antes de aplicarse.
- **Dependencias nuevas**: `PROC_GET_ENCUESTAS_CONF_SER_FUT` (nuevo) y `Get_Serv_Sep_Fecha` (ya
  existe, usado hoy solo por `funeraria_calendario_cierre`; se linkea también a este formulario
  nuevo) en `dependencias/dependencias.json` del formulario nuevo.
