**Tarea JKmate:** #6753 -- Reemplazar mock de stat cards por datos reales en vista "Consultar documentación"

## Why

Las 4 stat cards de la vista "Consultar documentación" del formulario `dashboardDocumentacionProcesos`
muestran hoy valores quemados en el HTML (`HTMLBOX_STATS_CONSULTAR_DOC`), sin ningún cálculo real
detrás. El resto del dashboard ya resolvió este mismo problema para la vista "Prioridad por tickets"
(capability `panel-motivo-tickets-datos-reales` + `PROC_GET_STATS_PRIORIDAD_DASHD`), así que existe un
patrón probado para reemplazar el mock de estas tarjetas por datos reales calculados desde
`ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES`.

## What Changes

- Crear un stored procedure nuevo (`PROC_GET_STATS_CONSULTA_DASHD`, naming resuelto con
  `firebird-conventions` -- ver design.md) que calcule, desde `ARTICULOS_HELPDESK` +
  `ARTICULOS_HELPDESK_VERSIONES`, los 4 valores hoy hardcodeados: procesos con guía de usuario
  publicada, con guía técnica publicada, con video, y sin ninguna documentación (cada uno con su
  cantidad y, donde aplica, porcentaje sobre la cantidad de procesos con al menos un artículo en
  `ARTICULOS_HELPDESK`).
- Crear el webservice correspondiente desde ese procedure y linkearlo al formulario
  `dashboardDocumentacionProcesos` (con confirmación explícita antes de linkear, y declarándolo en
  `dependencias/dependencias.json`).
- Modificar el control `HTMLBOX_STATS_CONSULTAR_DOC` (`COD_PROCESO_SISTEMA_CONTROL` 170772656) para
  que cada valor/subtítulo tenga un `id` propio (mismo patrón que `HTMLBOX_STATS_PRIORIDAD_TICKETS`:
  `STAT_..._VALOR` / `STAT_..._SUB`) en vez de texto fijo.
- Agregar una función `cargarStatsConsultarDocumentacion()` en `eventos/170771186-FORM_onLoad.js` que
  llame al webservice nuevo vía `WebserviceJKMT.Ejecutar` y pinte los 4 valores, siguiendo el mismo
  patrón que `cargarStatsPrioridadTickets()` ya existente.
- La grilla `GRID_CONSULTAR_DOC_PROC` y el select de filtro de esa misma vista siguen 100% mockeados;
  no se tocan en este change.

## Capabilities

### New Capabilities

(ninguna -- este change modifica el comportamiento de una capability existente, no introduce una
capability nueva)

### Modified Capabilities

- `dashboardDocumentacionProcesos/mock-vista-consultar-documentacion`: el requirement "Stat cards de
  la vista 'Consultar documentación'" deja de describir valores quemados/mock y pasa a exigir que las
  4 stat cards muestren datos reales calculados desde `ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES`/
  `PROCESOS_SISTEMAS`. Los demás requirements de esa capability (select de filtro vacío, grilla mock,
  paneles de prioridad ausentes) no cambian.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771186-dashboardDocumentacionProcesos/` --
  control `HTMLBOX_STATS_CONSULTAR_DOC` y evento `eventos/170771186-FORM_onLoad.js`.
- **Tools MCP para el cambio estructural**: `modificar_control` (para agregar los `id` a
  `HTMLBOX_STATS_CONSULTAR_DOC`), `crear_webservice_desde_procedure` y `linkear_webservice_formulario`
  (para el webservice nuevo), seguido de `compilar_y_previsualizar`.
- **Cambios de BD**: creación de un stored procedure nuevo (`PROC_GET_STATS_CONSULTA_DASHD`) --
  ningún DDL/INSERT se ejecuta directo, el script se
  escribe en `db-scripts/dashboardDocumentacionProcesos/pendientes/` a la espera de confirmación del
  desarrollador.
- **Dependencias nuevas a declarar en `dependencias.json`**: el webservice generado a partir del
  procedure nuevo (creación, no modificación de uno existente -- no aplica `JKMT_DONDE_SE_USA`).
