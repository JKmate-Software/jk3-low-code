**Tarea JKmate:** #6225 -- Kanban Mis Tareas: estilo diferenciado para tarjetas de descanso en curso

## Why

En el tablero Kanban de `170421183-misTareas`, las tarjetas de tareas en curso (`EN_CURSO`) de tipo
descanso (`tarea.ES_DESCANSO`) hoy se ven igual que una tarjeta de tarea normal: borde izquierdo con
el color de prioridad, badge de prioridad visible y línea divisoria bajo el timer. Ninguno de esos
tres elementos aporta información útil para un descanso (no tiene prioridad real, y la línea divisoria
es puramente estética), lo que dificulta distinguir de un vistazo una tarjeta de descanso activa de
una tarjeta de tarea real activa.

## What Changes

- En `construirTarea(tarea)` (`eventos/170421183-FORM_SCRIPTS.js`), cuando la tarjeta está en estado
  `EN_CURSO` y es de descanso (`ES_DESCANSO === 1 || ES_DESCANSO === true`):
  - El `border-left` del `card-body` pasa a ser `#888888` en vez de `prio.color`.
  - Se oculta el badge de prioridad (`<span class="badge ${prio.badge}">`).
  - El contenedor del timer (`contenedorCentro`, clases `border-top border-bottom`) deja de tener
    `border-bottom`, conservando `border-top`.
- Ninguna tarjeta de descanso que no esté `EN_CURSO` (pendiente/finalizada) ni ninguna tarjeta de
  tarea normal cambia su apariencia actual.

## Capabilities

### New Capabilities
- `misTareas/estilo-card-descanso-en-curso`: estilo visual diferenciado (borde izquierdo, badge de
  prioridad y borde inferior del timer) para tarjetas de descanso en curso en el tablero Kanban de
  `170421183-misTareas`.

### Modified Capabilities

(ninguna -- no se modifica el comportamiento de capabilities ya existentes como
`misTareas/identificador-card-descanso` o `misTareas/tarjetas-descanso-compartido`, que cubren otros
aspectos de la tarjeta de descanso.)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`,
  función `construirTarea(tarea)` (secciones del `card-body` border-left, badge de prioridad y
  `contenedorCentro` del timer).
- **Tools MCP**: ninguna -- el cambio es edición directa del `.js` de un evento ya existente (según
  `CLAUDE.md`, modificar código de un evento existente no requiere `crear_evento_*`), seguida de
  `compilar_y_previsualizar` tras aplicar los cambios.
- **Cambios de BD**: sin cambios de esquema -- no hay tareas de BD en este change.
- **Dependencias nuevas**: ninguna a declarar en `dependencias/dependencias.json`.
