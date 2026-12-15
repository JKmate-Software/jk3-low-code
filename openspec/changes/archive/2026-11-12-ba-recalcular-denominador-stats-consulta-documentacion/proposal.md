**Tarea JKmate:** #6761 -- Recalcular denominador de stat cards de "Consultar documentación" sobre todos los procesos del sistema

## Why

Las 4 stat cards de la vista "Consultar documentación" (`HTMLBOX_STATS_CONSULTAR_DOC`) calculan hoy
sus valores y porcentajes contra `TOTAL_PROCESOS_CON_ARTICULO` (144, solo procesos de
`PROCESOS_SISTEMAS` que ya tienen algún artículo en `ARTICULOS_HELPDESK`), mientras que la grilla
hermana de la misma vista (`GRID_CONSULTAR_DOC_PROC`, conectada a datos reales en la tarea #6759)
lista el universo completo de `PROCESOS_SISTEMAS` (5058 filas). Esa diferencia de denominador hace
que las stat cards no reflejen la cantidad real de filas que el usuario ve en la grilla debajo.

El desarrollador pidió además acotar ese universo a los procesos relevantes del sistema: solo los que
tienen `JKMTWEB3=1` (2090 de 5058), en vez del total sin filtrar de `PROCESOS_SISTEMAS`.

## What Changes

- `PROC_GET_STATS_CONSULTA_DASHD` pasa a calcular sus 4 métricas (y sus porcentajes) sobre los
  procesos de `PROCESOS_SISTEMAS` con `JKMTWEB3=1` (2090 de 5058), no sobre los 144 procesos que ya
  tienen algún artículo asociado.
- El campo de salida `TOTAL_PROCESOS_CON_ARTICULO` se renombra a `TOTAL_PROCESOS_SISTEMA` para
  reflejar el nuevo significado (universo de procesos `JKMTWEB3=1`, no "con artículo").
- `GUIA_USUARIO_PUB`, `GUIA_TECNICA_PUB` y `CON_VIDEO_PUB` (y sus `PCT_*`) pasan a contarse sobre
  ese mismo universo `JKMTWEB3=1`, reutilizando el criterio de `EXISTS` + `ESTADO='Publicado'` ya
  usado en `PROC_GET_PROCESOS_DASHD`/`PROC_GET_DOC_PROCESOS_DASHD`.
- `SIN_DOCUMENTACION` pasa a contar los procesos del universo `JKMTWEB3=1` que no cumplen ninguno de
  los 3 criterios anteriores.
- La función `cargarStatsConsultarDocumentacion` en `eventos/170771186-FORM_onLoad.js` se actualiza
  para leer `TOTAL_PROCESOS_SISTEMA` en lugar de `TOTAL_PROCESOS_CON_ARTICULO`.

**Fuera de alcance de este change**: `GRID_CONSULTAR_DOC_PROC`/`PROC_GET_DOC_PROCESOS_DASHD` (la
grilla hermana) todavía no filtra por `JKMTWEB3` y sigue listando el total sin filtrar (5058 filas).
Mientras esa grilla no se actualice en una tarea aparte, el denominador de las stat cards (2090) no
va a coincidir con el total de filas que el usuario ve en la grilla debajo.

## Capabilities

### New Capabilities
- `dashboardDocumentacionProcesos/stats-consulta-documentacion-universo-total`: cálculo de las 4 stat
  cards de "Consultar documentación" sobre el universo total de procesos del sistema (no solo los que
  tienen artículo asociado). No existe hoy un spec que documente el comportamiento real (con datos) de
  estas stat cards -- `mock-vista-consultar-documentacion` solo describe la versión mockeada previa a
  la tarea #6759, y `grilla-consultar-documentacion-datos-reales` cubre exclusivamente la grilla.

### Modified Capabilities
_(sin cambios de requirements en capabilities existentes)_

## Impact

- **Formulario/código afectado**: `JK3-ADA/Forms/170771186-dashboardDocumentacionProcesos/` --
  evento `eventos/170771186-FORM_onLoad.js` (función `cargarStatsConsultarDocumentacion`), control
  `HTMLBOX_STATS_CONSULTAR_DOC`.
- **Tools MCP**: ninguna -- este change no modifica controles/columnas de grilla, solo el JS de un
  evento ya existente (edición directa del `.js`, seguida de `compilar_y_previsualizar`) y un
  stored procedure.
- **Cambios de BD**: sí -- `ALTER PROCEDURE PROC_GET_STATS_CONSULTA_DASHD` (cambia la lógica de
  cálculo y renombra `TOTAL_PROCESOS_CON_ARTICULO` a `TOTAL_PROCESOS_SISTEMA`). El script se escribe
  en `db-scripts/dashboardDocumentacionProcesos/pendientes/` y espera confirmación explícita del
  desarrollador antes de ejecutarse.
- **Dependencias nuevas**: ninguna -- `PROC_GET_STATS_CONSULTA_DASHD` ya está linkeado en
  `dependencias/dependencias.json` del formulario.
