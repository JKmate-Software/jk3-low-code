**Tarea JKmate:** #6171 -- Card de misTareas: reemplazar #D-ID por "Descanso" en tareas de descanso

## Why

En el tablero kanban de `abm/misTareas` (170421183-misTareas), la card de una tarea de descanso
muestra el mismo identificador `#D-<COD_ASIGNACION_JK3>` que una tarea de trabajo normal. Ese
identificador no tiene ninguna utilidad para el usuario cuando la fila es un descanso, y genera
confusión visual al mezclarse con las cards reales de trabajo.

## What Changes

- En la función que arma el HTML de cada card kanban (evento `FORM_SCRIPTS` del formulario,
  `eventos/170421183-FORM_SCRIPTS.js`), cuando `tarea.ES_DESCANSO` sea verdadero (`1`/`true`), el
  `<span>` que hoy siempre renderiza `#D-${tarea.COD_ASIGNACION_JK3}` debe mostrar el texto
  genérico "Descanso" en su lugar.
- Cuando `tarea.ES_DESCANSO` sea falso (`0`/`false`), se mantiene el comportamiento actual
  (`#D-<id>`).
- Cambio puramente visual: no toca `data-id` de la card (sigue usando `claveTarea(tarea)`), ni el
  título del modal de detalle, ni ningún webservice/procedure.

## Capabilities

### New Capabilities
- `misTareas/identificador-card-descanso`: la card kanban de una tarea de descanso muestra
  "Descanso" en vez de `#D-<id>` como identificador visible.

### Modified Capabilities
(ninguna — no se modifica el comportamiento de ninguna capability existente; en particular,
`misTareas/tarjetas-descanso-compartido` cubre la identidad de la card ante datos compartidos, no
el texto del identificador visible, así que no se ve afectada.)

## Impact

- **Formulario:** `abm/misTareas` (170421183-misTareas).
- **Archivo/evento:** `eventos/170421183-FORM_SCRIPTS.js` — función que arma el HTML de la card
  kanban (línea ~499 al momento de esta propuesta), condicionando el `<span>` del identificador
  según `tarea.ES_DESCANSO`.
- **Tools MCP:** ninguna — es edición directa del `.js` de un evento ya existente (permitido por
  `CLAUDE.md`), no requiere `crear_control`/`modificar_control` ni recompilar estructura.
- **Cambios de BD:** sin cambios de esquema. No se agrega ninguna tarea de DB (no hay DDL ni
  INSERT involucrados).
- **Dependencias:** sin dependencias nuevas a declarar en `dependencias/dependencias.json`.
