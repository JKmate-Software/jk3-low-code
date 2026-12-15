## Context

Ver proposal.md - Why. El patrón a replicar ya existe en el mismo formulario
(`170771186-dashboardDocumentacionProcesos`) para la vista "Prioridad por tickets":
`PROC_GET_STATS_PRIORIDAD_DASHD` + `cargarStatsPrioridadTickets()` en
`eventos/170771186-FORM_onLoad.js`, pintando sobre spans con ID dentro de
`HTMLBOX_STATS_PRIORIDAD_TICKETS`.

Se verificó contra la base real (`query_database`) que el denominador "64" hoy hardcodeado en
`HTMLBOX_STATS_CONSULTAR_DOC` no corresponde a ningún filtro de "proceso activo" sobre
`PROCESOS_SISTEMAS` (`ANULADO`, `ES_PROCESO_WEB`, etc. dan conteos muy distintos, del orden de
miles). El desarrollador confirmó que el denominador real a usar es la cantidad de procesos
distintos con al menos un artículo en `ARTICULOS_HELPDESK` (144 en la base actual) -- "64" era solo
un valor de ejemplo del mock, no un número a replicar.

El criterio para "con video" tampoco tenía precedente en `PROC_GET_STATS_PRIORIDAD_DASHD`, pero sí
existe ya resuelto en `PROC_GET_PROCESOS_DASHD` (mismo formulario, columna `VIDEO` de la grilla
"Prioridad por tickets"): `EXISTS` sobre `ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES` con
`URL_VIDEO IS NOT NULL` y `V.ESTADO = 'Publicado'`, sin filtrar por `AUDIENCIA`. Se reusa ese mismo
criterio para consistencia dentro del formulario.

## Goals / Non-Goals

**Goals:**
- Un único procedure nuevo que devuelva los 4 valores (y sus porcentajes, donde aplica) en una sola
  invocación, igual que `PROC_GET_STATS_PRIORIDAD_DASHD`.
- Reusar exactamente el mismo patrón de pintado en el frontend (IDs de spans, manejo de error con
  `BSAlert`, llamada con `WebserviceJKMT.Ejecutar`) que ya usa `cargarStatsPrioridadTickets()`.

**Non-Goals:**
- No se resuelve el mock de la grilla `GRID_CONSULTAR_DOC_PROC` ni del select de filtro de esta
  misma vista (fuera de alcance, ver proposal.md).
- No se agrega ningún parámetro de período/filtro a este procedure -- a diferencia de
  `PROC_GET_STATS_PRIORIDAD_DASHD` (que recibe `P_DIAS_PERIODO`), estas 4 tarjetas son un snapshot
  del estado actual de la documentación, sin ventana temporal.

## Decisions

- **Nombre del procedure: `PROC_GET_STATS_CONSULTA_DASHD`** (29 caracteres, dentro del límite de 31
  de Firebird 3). Sigue el mismo patrón `PROC_GET_STATS_<VISTA>_DASHD` que el procedure hermano
  `PROC_GET_STATS_PRIORIDAD_DASHD`, usando "CONSULTA" como forma corta de "Consultar documentación"
  (no entra "CONSULTAR_DOC" completo dentro del límite de longitud). Alternativa descartada:
  `PROC_GET_STATS_CONSULTAR_DOC_DASHD` (34 caracteres, excede el límite).
- **Un solo SELECT por valor, sin parámetros de entrada**: el procedure no recibe parámetros (a
  diferencia de su hermano, que recibe `P_DIAS_PERIODO`), porque no hay ventana temporal en este
  cálculo -- es el estado actual de la documentación.
- **Contrato de retorno**: este procedure es invocado directamente por el webservice (la app
  externa lo llama sin intermediarios), así que aplica el contrato `RESULTADO`/`MENSAJE_ERROR` de
  `firebird-conventions`, igual que otros procedures públicos invocados directo desde JS de eventos
  en este mismo formulario.
- **Denominador único (`TOTAL_PROCESOS_CON_ARTICULO`)**: se calcula una sola vez
  (`COUNT(DISTINCT COD_PROCESO_SISTEMA)` sobre `ARTICULOS_HELPDESK` con `COD_PROCESO_SISTEMA IS NOT
  NULL`) y se reutiliza para los 3 porcentajes, en vez de recalcularlo en cada bloque -- evita
  inconsistencia entre tarjetas si el valor cambiara a mitad de ejecución.
- **IDs de spans**: `STAT_CONSULTA_GUIA_USUARIO_VALOR`/`_SUB`,
  `STAT_CONSULTA_GUIA_TECNICA_VALOR`/`_SUB`, `STAT_CONSULTA_VIDEO_VALOR`/`_SUB`,
  `STAT_CONSULTA_SIN_DOC_VALOR`/`_SUB` -- mismo prefijo `STAT_` + sufijo `_VALOR`/`_SUB` que
  `HTMLBOX_STATS_PRIORIDAD_TICKETS`, con el calificador `CONSULTA` para distinguir la vista.
- **Momento de carga**: `cargarStatsConsultarDocumentacion()` se llama desde el arranque de
  `FORM_onLoad`, igual que `cargarStatsPrioridadTickets()`, sin esperar a que la vista esté visible
  -- las stat cards no son tablas DataTables, así que no aplica el bug de contenedor oculto que sí
  afecta a la grilla de esta vista.

## Risks / Trade-offs

- [El denominador "procesos con al menos un artículo" crece con el tiempo a medida que se documentan
  procesos nuevos, lo que puede bajar el porcentaje mostrado incluso sin perder documentación
  existente] → comportamiento esperado y consistente con cómo ya funciona
  `PROC_GET_STATS_PRIORIDAD_DASHD` para "procesos sin guía"; no requiere mitigación.
- [Un proceso con `COD_PROCESO_SISTEMA` en `ARTICULOS_HELPDESK` pero sin fila en
  `ARTICULOS_HELPDESK_VERSIONES`, o con todas sus versiones no publicadas, cuenta en el denominador
  pero no en ningún numerador] → correcto: ese proceso aporta al "sin ninguna documentacion" y no
  se pierde silenciosamente.

## Migration Plan

- Sin impacto en datos existentes; es un procedure y un webservice nuevos, más un control HTML
  modificado (agregar `id`s, sin quitar el texto visible). Script SQL del procedure queda en
  `db-scripts/dashboardDocumentacionProcesos/pendientes/` a la espera de confirmación del
  desarrollador para ejecutarlo (ver proposal.md - Impact).
- Rollback: si el webservice nuevo fallara, el control queda con los spans vacíos (JS no pinta
  valores) en vez de romper la vista -- ver manejo de error con `BSAlert` en el patrón ya existente.
