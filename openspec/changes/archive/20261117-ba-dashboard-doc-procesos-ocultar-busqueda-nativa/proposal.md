**Tarea JKmate:** #6789 -- Dashboard documentacion procesos: ocultar busqueda nativa de GRID_CONSULTAR_DOC_PROC sin romper la de GRID_PRIORIDAD_DOC_PROC

## Why

En `abm/dashboardDocumentacionProcesos` sigue visible la barra de búsqueda nativa de DataTables de
`GRID_CONSULTAR_DOC_PROC` (panel "Consultar documentación"), duplicando al input custom
`BUSCAR_CONSULTAR_DOC_DASHD`. Ocultarla a ciegas es riesgoso porque `moverBusqueda()`
(`Plantillas/Portal de Tickets/plantilla.js`) rebindea el selector global `.barraBusqueda` contra la
última grilla cargada, y ambos inputs custom del formulario (`BUSCAR_PRIORIDAD_DASHD` y
`BUSCAR_CONSULTAR_DOC_DASHD`) comparten hoy esa misma clase — el load tardío de
`GRID_CONSULTAR_DOC_PROC` (recién al entrar a su pestaña) puede pisar el binding de
`BUSCAR_PRIORIDAD_DASHD`, dejándolo apuntando al filtro equivocado. Ya existe este mismo patrón de bug
resuelto en `abm/misTareas` (change `ba-fix-modal-archivados-mistareas`).

## What Changes

- Ocultar por defecto (vía CSS, no solo "tapado" visual) los contenedores nativos de DataTables
  `DataTables_Table_0_filter` y `DataTables_Table_1_filter` de ambas grillas del formulario.
- Separar la clase de binding de `BUSCAR_CONSULTAR_DOC_DASHD` de la de `BUSCAR_PRIORIDAD_DASHD` (mismo
  enfoque que `abm/misTareas`: clase propia en vez de reusar `.barraBusqueda`), y re-bindear
  explícitamente cada input contra el `$filtroReal` correcto después de que corre `moverBusqueda()`.
- Garantizar que el orden de carga (primero `GRID_PRIORIDAD_DOC_PROC`, después
  `GRID_CONSULTAR_DOC_PROC` al cambiar de pestaña) no rompa el binding del input que ya estaba
  funcionando.

## Capabilities

### New Capabilities

- `dashboardDocumentacionProcesos/busqueda-custom-grillas-aislada`: cada input de búsqueda custom
  filtra exclusivamente su propia grilla, con la barra nativa de DataTables de ambas grillas oculta
  por defecto, sin importar el orden en que el usuario navega entre pestañas.

### Modified Capabilities

(ninguna — las capabilities existentes de cada grilla documentan columnas y data source, no el
mecanismo de búsqueda; no cambian sus requisitos)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771186-dashboardDocumentacionProcesos/` — evento
  ya existente `eventos/170771186-FORM_onLoad.js` (edición directa del `.js`, sin tool MCP de
  estructura).
- **Tools MCP**: ninguna de estructura (`crear_control`/`modificar_control`, etc.) — el cambio es
  puramente de JS/CSS dentro de un evento ya existente. Sí corresponde `compilar_y_previsualizar`
  después de editar el `.js`.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna — no se agrega ni se usa ningún webservice/browser/reporte nuevo.
