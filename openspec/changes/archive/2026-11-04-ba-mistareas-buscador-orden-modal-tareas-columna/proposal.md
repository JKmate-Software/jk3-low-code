**Tarea JKmate:** #6620 — Copiar barra de busqueda + orden de modal-archivados en modal-tareas-columna (abm/misTareas)

## Why

`#modal-tareas-columna` (`abm/misTareas`) solo tiene el buscador nativo de DataTables sobre
`GRID_TAREAS_COLUMNA`, y además arrastra un CSS (tarea JKmate #6614) que fuerza ese buscador a la
izquierda invirtiendo el orden por defecto de DataTables. El usuario validó el modal en general,
pero pide alinear su barra superior con el patrón ya probado en `#modal-archivados` (input "Buscar"
+ select "Ordenar por") y volver al orden por defecto de DataTables.

## What Changes

- Eliminar en `form.html` el CSS que fuerza el orden del `dataTables_wrapper` de
  `GRID_TAREAS_COLUMNA` (reglas `order: 2`/`order: 1` de la tarea JKmate #6614).
- Agregar, arriba de `GRID_TAREAS_COLUMNA` dentro de `#modal-tareas-columna`, un input "Buscar" +
  un select "Ordenar por" ("Mas recientes" / "Mas antiguos"), con el mismo estilo visual que
  `CONTROL_FORM_170422488` / `CONTROL_FORM_170422489` de `#modal-archivados`.
- El reordenamiento de `#modal-tareas-columna` opera **client-side** sobre el array `tareas` que ya
  arma `abrirModalTareasColumna()` (combina tarjetas activas del DOM + paginación pendiente de esa
  columna) — a diferencia de `#modal-archivados`, que reconsulta `GET_ASIGNACION_DESARROLLADORES`
  con `IN_ORDEN_DESC`. No hay llamada a webservice nueva: "Mas recientes" conserva el orden actual
  del array (el mismo orden ya usado por la columna del tablero), "Mas antiguos" lo invierte.
- El input "Buscar" de `#modal-tareas-columna` filtra client-side sobre las mismas `filas` ya
  calculadas (no agrega filtrado server-side).

## Capabilities

### New Capabilities
- `misTareas/busqueda-orden-modal-tareas-columna`: define el input "Buscar" + select "Ordenar por"
  de `#modal-tareas-columna`, su reordenamiento/filtrado client-side sobre el array ya armado por
  `abrirModalTareasColumna()`, y la eliminación del CSS que forzaba el buscador nativo de DataTables
  a la izquierda.

### Modified Capabilities
(ninguna — no cambia el comportamiento de `#modal-archivados`, que queda como referencia intacta)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/` (`abm/misTareas`):
  - `form.html` (solo lectura, se regenera): eliminar reglas CSS de
    `#GRID_TAREAS_COLUMNA .dataTables_wrapper > .row:first-child > div:first-child`/`div:last-child`
    (líneas ~1333-1338, comentario tarea JKmate #6614) — vía edición del evento/estructura que las
    generó, no editando `form.html` a mano.
  - `eventos/170421183-FORM_SCRIPTS.js`: extender `abrirModalTareasColumna()` (o una función propia
    invocada desde ahí) para ordenar/filtrar client-side; nuevo listener `change`/`input` para los
    controles nuevos.
- **Tools MCP para el cambio estructural**: `crear_control` para el input "Buscar" y el select
  "Ordenar por" dentro de `#modal-tareas-columna` (reutilizar tipos de control ya usados en
  `#modal-archivados`: `INPUT TEXT` y `SELECT`, no `SELECT AJAX`, ya que la lista de opciones es
  estática). Protocolo obligatorio: `compilar_y_previsualizar` después del lote de cambios.
- **Cambios de BD**: sin cambios de esquema — no hay DDL ni INSERT, es un cambio puramente de UI +
  JS de eventos.
- **Dependencias nuevas**: ninguna (no se invoca ningún webservice/browser/reporte nuevo).
