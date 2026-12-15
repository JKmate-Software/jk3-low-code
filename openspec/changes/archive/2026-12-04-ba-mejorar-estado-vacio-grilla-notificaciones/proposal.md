**Tarea JKmate:** #7109 -- Mejorar estado vacío de la grilla de notificaciones (ABM Notificaciones)

## Why

Cuando `GRID_NOTIFICACIONES` (formulario `notificaciones`) no trae resultados, el usuario ve un
estado vacío poco claro/prolijo. Ya existe un patrón establecido para esto en otras grillas del
sistema (`mostrarMensajeVacio()` de la plantilla "Portal de Tickets", usado en
`GRID_MISTICKETS`/`GRID_MISFACTURAS`/`GRID_ARCHIVADOS`), pero `GRID_NOTIFICACIONES` no lo replica
todavía.

## What Changes

- Agregar a `GRID_NOTIFICACIONES` un mensaje de estado vacío ("No se encontraron notificaciones.")
  con ícono + texto centrado/atenuado, mostrado solo cuando la grilla no trae registros.
- Replicar el mismo patrón visual y de timing que `mostrarMensajeVacio()`: selector acotado al
  contenedor de `GRID_NOTIFICACIONES` (nunca un selector global), insertando el bloque después de
  `.dataTables_scroll` y sacando cualquier `.mensaje-sin-resultados` previo antes de reevaluar; si el
  wrapper `.dataTables_scroll` ya existe, pintar directo, si no, esperar `draw.dt` acotado a esa
  grilla puntual (`$grid.one("draw.dt", ...)`).
- Sin cambios cuando la grilla sí trae notificaciones.

## Capabilities

### New Capabilities
- `notificaciones/estado-vacio-grilla-notificaciones`: define el mensaje y comportamiento de estado
  vacío de `GRID_NOTIFICACIONES` en el formulario `notificaciones`.

### Modified Capabilities
(ninguna -- no cambia ningún requirement de `notificaciones/grilla-notificaciones-agrupadas` ni de
otra capability existente; el comportamiento con datos no se modifica)

## Impact

- **Código/formulario afectado**: `notificaciones` (ID `170771189`), evento JS de
  `GRID_NOTIFICACIONES` (carga/draw de la grilla; ver design.md para decidir si se engancha en
  `GRID_NOTIFICACIONES_ONPINTARCELDA` o en el evento de carga de datos de la grilla).
- **Tools MCP para el cambio estructural**: ninguna -- no se agregan/modifican controles, columnas de
  grilla ni eventos nuevos (se edita el `.js` de un evento ya existente, según las reglas del repo).
- **Cambios de BD**: sin cambios de esquema -- no hay tareas de BD en este change.
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
