**Tarea JKmate:** #6105 -- Kanban Mis Tareas: modal de finalizar al arrastrar tarea incompleta a Finalizada/Finaliza desarrollo

## Why

En el kanban de "Mis Tareas" (`170421183-misTareas`), arrastrar una tarea con avance <100% hacia
"Finalizada" o "Finaliza desarrollo" abre hoy el mismo `modal-detener` pensado para pausar (detener)
una tarea que sigue activa: botón "Detener", selector de porcentaje editable y nota de
"Iniciar/Detener tarea". Ese modal no refleja que mover una tarea a una columna terminal es un cierre
definitivo, no una pausa -- el desarrollador puede dejarla en cualquier porcentaje pese a que la
columna de destino implica 100% de avance.

## What Changes

- Cuando se arrastra una tarea con avance <100% hacia "Finalizada" o "Finaliza desarrollo", sin
  distinción de la columna de origen (incluido el caso, hoy más común, de arrastrar desde
  `EN_CURSO`), `modal-detener` pasa a comportarse como un modal de "Finalizar":
  - El botón de confirmación (`CONTROL_FORM_17042411`) muestra el texto "Finalizar" en vez de
    "Detener".
  - El selector de porcentaje de avance se autocompleta a 100, queda visible pero
    deshabilitado/bloqueado para edición.
  - El texto/nota del modal dice "Finalizar tarea" en vez de "Iniciar tarea"/"Detener tarea".
- Si la tarea arrastrada ya tiene 100% de avance, el comportamiento no cambia (no hay nada que
  forzar).
- El resto del comportamiento existente de `modal-detener` (selector "Motivo de pausa" y su bloqueo
  cuando corresponde, gobernado por `misTareas/forzar-descanso-al-finalizar-unica-tarea`; bloqueo de
  mover una tarea de descanso activa, gobernado por `misTareas/bloqueo-mover-descanso-activo`) sigue
  sin cambios.

## Capabilities

### New Capabilities
- `misTareas/finalizar-drag-columna-terminal`: comportamiento de `modal-detener` como modal de
  "Finalizar" (botón, porcentaje forzado a 100 y bloqueado, nota) al arrastrar una tarea con avance
  <100% hacia una columna terminal (Finalizada / Finaliza desarrollo).

### Modified Capabilities
(ninguna -- las capabilities existentes `misTareas/forzar-descanso-al-finalizar-unica-tarea` y
`misTareas/bloqueo-mover-descanso-activo` no cambian de requisitos, solo siguen aplicando sin
modificación dentro del mismo modal)

## Impact

- **Código/formulario afectado**: formulario `170421183-misTareas`, JS de eventos del kanban
  (drag/drop de columnas, handler `onEnd` del Sortable) donde hoy se decide si/cómo abrir
  `modal-detener`. IDs exactos del selector de porcentaje y del control de nota dentro del modal no
  están confirmados de antemano -- se relevan en la fase de apply, no en esta propuesta.
- **Tools MCP para el cambio estructural**: `modificar_control` (para el selector de porcentaje, si
  hace falta agregarle estado disabled) y edición directa de los `.js` de eventos ya existentes (no
  se crean eventos nuevos, según lo relevado hasta ahora -- confirmar en apply).
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna -- no se detecta un webservice/browser/reporte nuevo a declarar en
  `dependencias/dependencias.json`.
