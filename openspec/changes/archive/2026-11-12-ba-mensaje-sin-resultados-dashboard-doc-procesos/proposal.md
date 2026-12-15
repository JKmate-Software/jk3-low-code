**Tarea JKmate:** #6775 -- Mensaje de sin resultados en grillas de dashboardDocumentacionProcesos

## Why

Las dos grillas de `abm/dashboardDocumentacionProcesos` (`GRID_PRIORIDAD_DOC_PROC` y
`GRID_CONSULTAR_DOC_PROC`) no dan ningún feedback visual cuando el webservice que las llena devuelve
0 filas: quedan en blanco, sin distinguir si no hay datos, si falló la carga o si todavía está
cargando. La plantilla "Portal de Tickets" ya resuelve este mismo problema con un mensaje de "sin
resultados" acotado por grilla; conviene portar ese mismo patrón a este formulario.

## What Changes

- Portar a `eventos/170771186-FORM_onLoad.js` una función equivalente a `mostrarMensajeVacio` de
  `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, parametrizada por grid, reusada por ambas
  grillas (sin duplicar código).
- Invocarla con el texto "No se encontraron procesos." tras el llenado de `GRID_PRIORIDAD_DOC_PROC`
  (callback de éxito de `PROC_GET_PROCESOS_DASHD`) y de `GRID_CONSULTAR_DOC_PROC` (callback de éxito
  de `PROC_GET_DOC_PROCESOS_DASHD`, dentro de `cargarGrillaConsultarDocSiHaceFalta`).
- Bindear el evento `search.dt` de cada grilla para que el mensaje aparezca/desaparezca al filtrar con
  las barras de búsqueda ya existentes (`BUSCAR_PRIORIDAD_DASHD` / `BUSCAR_CONSULTAR_DOC_DASHD`).
- Mantener el selector de inserción acotado a cada grid puntual (nunca un selector global), evitando
  los dos bugs ya resueltos en la plantilla de referencia (mensaje cruzado entre grillas, y mensaje
  que nunca aparece en cargas síncronas por no chequear si el ancla ya existe antes de esperar
  `draw.dt`).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `dashboardDocumentacionProcesos/grilla-prioridad-tickets`: agrega el requerimiento de mostrar un
  mensaje de "sin resultados" (acotado a esta grilla) cuando `PROC_GET_PROCESOS_DASHD` devuelve 0
  filas, incluyendo la reacción al filtro de `BUSCAR_PRIORIDAD_DASHD`.
- `dashboardDocumentacionProcesos/grilla-consultar-documentacion-datos-reales`: agrega el mismo
  requerimiento de mensaje de "sin resultados" para `GRID_CONSULTAR_DOC_PROC` cuando
  `PROC_GET_DOC_PROCESOS_DASHD` devuelve 0 filas, incluyendo la reacción al filtro de
  `BUSCAR_CONSULTAR_DOC_DASHD`.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771186-dashboardDocumentacionProcesos/` →
  `eventos/170771186-FORM_onLoad.js` (edición directa del `.js` de evento ya existente, no requiere
  `crear_evento_formulario`).
- **Tools MCP**: ninguna de estructura (no se crean/modifican controles, columnas de grilla ni
  eventos nuevos) — solo edición directa del `.js`, seguida obligatoriamente de
  `compilar_y_previsualizar` al terminar (protocolo del repo, aplica igual aunque sea edición de un
  evento existente).
- **Cambios de BD**: sin cambios de esquema (no se toca `PROC_GET_PROCESOS_DASHD` ni
  `PROC_GET_DOC_PROCESOS_DASHD`, no hay DDL ni INSERT).
- **Dependencias nuevas**: ninguna — no se usa ningún webservice/browser/reporte adicional, solo
  lógica cliente sobre datos ya traídos.
