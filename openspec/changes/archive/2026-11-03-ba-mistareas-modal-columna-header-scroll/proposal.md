**Tarea JKmate:** #6611 -- Modal de columna en misTareas: título con formato de header + scroll solo en grilla

## Why

El modal `modal-tareas-columna` de `abm/misTareas` (`CONTROL_FORM_17042365`) ya muestra la grilla
`GRID_TAREAS_COLUMNA` con las tareas de una columna puntual del tablero kanban, pero su título no
identifica visualmente de qué columna proviene (no lleva el círculo de color que ya usan los headers
de columna) y el scroll vertical abarca el modal completo en vez de quedar acotado a la grilla, por
lo que al scrollear se pierde de vista el título y cualquier control de acción superior.

## What Changes

- El título del modal `modal-tareas-columna` antepone el círculo de color
  (`<span class="p-2 rounded-circle d-inline-block" style="background-color: ...;">`) de la columna
  de origen, reutilizando el color real de esa columna (no un valor hardcodeado). El texto del
  título se mantiene igual, en negrita.
- El contenido del modal (fuera de la grilla) deja de tener scroll vertical propio; el scroll
  vertical queda confinado únicamente al contenedor `.dataTables_scrollBody` de
  `GRID_TAREAS_COLUMNA`.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/modal-detalle-columna-tablero`: se agrega el requisito de que el título del modal
  muestre el círculo de color de la columna de origen, y se acota el scroll vertical del modal
  exclusivamente a `.dataTables_scrollBody` de la grilla interna.

## Impact

- **Formulario afectado**: `abm/misTareas` (`170421183-misTareas`), control `CONTROL_FORM_17042365`
  (tablero kanban) y modal `modal-tareas-columna` / grilla `GRID_TAREAS_COLUMNA`.
- **Tools MCP para el cambio estructural**: ninguna prevista — es ajuste de markup/CSS del modal
  existente y del JS que lo abre (`eventos/170421183-FORM_SCRIPTS.js`, función que dispara el click
  de `icon-eye` sobre el header de columna). Si al implementar se requiere tocar estructura de
  control, usar `modificar_control`/`crear_evento_*` según corresponda.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna — no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
