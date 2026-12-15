## Context

`abrirModalTareasColumna(estadoBD)` (`eventos/170421183-FORM_SCRIPTS.js`, ~línea 1798) arma el array
`tareas` combinando `.kanban-card[data-activa="true"]` ya renderizadas en el DOM con
`window.kanbanPaginacion[estadoBD].tareas`, filtra descansos, mapea a `filas` (HTML ya formateado
por celda) y pinta con `FuncionesGrillas.llenarGrillaConPost('GRID_TAREAS_COLUMNA', filas, ...)`.
No hay ninguna llamada a `WebserviceJKMT.Ejecutar` en esta función — el orden de `tareas` es el
mismo orden ya usado por la columna del tablero (no una fecha). Por contraste, `#modal-archivados`
reconsulta `GET_ASIGNACION_DESARROLLADORES` con `IN_ORDEN_DESC` cada vez que cambia su select (ver
`misTareas/orden-modal-archivados-por-fecha`, que ordena por `FECHA_HORA_CREA` real): ese mecanismo
no aplica acá, porque `GRID_TAREAS_COLUMNA` no tiene su propio webservice de carga.

El CSS de `form.html` líneas ~1333-1338 (tarea JKmate #6614) fuerza `order: 2`/`order: 1` sobre los
hijos de `.dataTables_wrapper > .row:first-child` de `GRID_TAREAS_COLUMNA`, invirtiendo buscador
nativo (izquierda) y selector de longitud (derecha). Ese CSS no se genera por ninguna tool MCP —
vive en una `PANEL`/`SCRIPT` de estilos del formulario (confirmar ubicación exacta al implementar,
ver tasks.md).

## Goals / Non-Goals

**Goals:**
- Agregar input "Buscar" + select "Ordenar por" a `#modal-tareas-columna`, mismo patrón visual que
  `#modal-archivados`.
- Reordenar/filtrar client-side el array ya armado por `abrirModalTareasColumna()`, sin tocar
  `WebserviceJKMT.Ejecutar` ni agregar un webservice nuevo.
- Quitar el CSS que fuerza el orden del `dataTables_wrapper` de `GRID_TAREAS_COLUMNA`.

**Non-Goals:**
- No se toca `#modal-archivados` ni `GET_ASIGNACION_DESARROLLADORES`.
- No se persiste la preferencia de orden/búsqueda entre aperturas del modal (se resetea cada vez
  que se abre, igual que hoy no hay estado persistido para este modal).
- No se decide si el buscador nativo de DataTables (`dataTables_filter`) se deshabilita; solo se le
  quita el forzado de posición. Si el usuario quiere ocultarlo del todo para no duplicar con el
  input nuevo, es una decisión de implementación a resolver con `activarBuscador`/configuración de
  DataTables al momento de tocar el control — no cambia el contrato de specs.md.

## Decisions

**Reordenar/filtrar en memoria, re-pintando con `llenarGrillaConPost`, en vez de pedir a
DataTables que ordene/filtre su propia tabla ya pintada.** `abrirModalTareasColumna()` ya controla
el array `tareas`/`filas` antes de pintar — es más simple y consistente con
`filtrarTareasKanban()` (mismo patrón ya usado en el tablero principal: filtrar en JS un array ya
cargado, nunca golpear el server) mantener esa misma función como única fuente de verdad: al
cambiar el select u el input, se recalcula `filas` a partir del `tareas` ya guardado (conviene
guardarlo en una variable de módulo, p. ej. `tareasColumnaActual`, seteada al abrir el modal) y se
vuelve a invocar `FuncionesGrillas.llenarGrillaConPost`. Alternativa descartada: dejar que DataTables
ordene/filtre sobre las celdas ya renderizadas (HTML con `<div>`/`<span>` embebido) — más frágil,
porque el sort nativo compararía el HTML de la celda en vez del dato real (ej. ordenar
`COD_ASIGNACION_JK3` por el string `'<div...># D-123...'`).

**"Mas recientes" = orden actual sin tocar, "Mas antiguos" = `.slice().reverse()`.** No hay
`FECHA_HORA_CREA` fiable como criterio uniforme para esta grilla (una tarjeta activa no
necesariamente trae el mismo campo que una pendiente de paginación con la misma semántica temporal);
el pedido explícito de la tarea JKmate #6620 es reflejar/invertir el orden ya usado por la columna,
no un orden por fecha nuevo.

**Reutilizar tipos de control `INPUT TEXT` y `SELECT`** (no `SELECT AJAX`) para los controles
nuevos, igual que `CONTROL_FORM_170422488`/`CONTROL_FORM_170422489` de `#modal-archivados` — la
lista de opciones del select es estática (dos ítems fijos), no amerita un `SELECT AJAX`.

## Risks / Trade-offs

- [Duplicar filtrado: el input nuevo filtra en JS, pero `dataTables_filter` nativo sigue visible y
  podría confundir al usuario si ambos aparecen] → al implementar, evaluar con el desarrollador si
  ocultar `dataTables_filter` de `GRID_TAREAS_COLUMNA` (no mencionado explícitamente en la tarea
  JKmate #6620, que solo pide no forzarlo a la izquierda) — documentar la decisión tomada en
  tasks.md al resolverla, no asumir en silencio.
- [Guardar `tareasColumnaActual` en una variable global del módulo puede pisarse si el modal se
  reabre para otra columna antes de cerrar el anterior] → reasignar esa variable al inicio de
  `abrirModalTareasColumna()`, igual que ya se reasignan `tareas`/`filas` en cada llamada.
