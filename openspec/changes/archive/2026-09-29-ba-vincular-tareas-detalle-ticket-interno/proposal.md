**Tarea JKmate:** #6180 -- Vincular tareas internas desde detalleTicketInterno (existente y nueva)

## Why

Hoy `abm/detalleTicketInterno` solo muestra las tareas internas ya asociadas a un ticket (grilla
`GRID_TAREAS`, recargada por `recargarTareas()` vía `PROC_GET_TAREAS_ASOCIADAS`), pero no tiene
forma de asociar una tarea desde el detalle del ticket: ni vincular una tarea propia ya existente,
ni crear una tarea nueva ya vinculada a ese ticket. El desarrollador que atiende un ticket interno
tiene que ir a `abm/misTareas` y asociar el ticket manualmente desde ahí, perdiendo contexto.

## What Changes

- Nuevo botón **"vincular tarea"** en `detalleTicketInterno`: abre una modal con una grilla
  seleccionable (clase `tabla-reducida tabla-select`, mismo patrón que la grilla `grillaselectasig`
  de `misTareas`) de tareas propias del usuario logueado, poblada con el webservice
  `GET_ASIGNACION_DESC` (`IN_COD_DESARROLLADOR`). Seleccionar una fila solo marca la selección; un
  botón "Vincular" dentro de la modal ejecuta `UDP_ASIGNACION_JK3` con todos los datos originales de
  la tarea seleccionada más `NRO_TICKET` = ticket actual (`codReclamo`). Al finalizar, se recarga
  `GRID_TAREAS` (`recargarTareas()`).
- Nuevo botón **"vincular tarea nueva"** en `detalleTicketInterno`: abre el mismo modal de creación
  de tarea que usa `misTareas` (`#modal-agregar-tarea` / `guardarNuevaTarea()` → `SET_ASIGNACION_JK3`),
  pero con el campo de ticket asociado (`#txtAsignarTicket`) oculto y precargado automáticamente con
  el ticket actual. Al guardar, se recarga `GRID_TAREAS`.
- No se modifica el modal de creación/edición de tarea cuando se abre normalmente desde `misTareas`.

## Capabilities

### New Capabilities
- `detalle_ticket_interno/vinculacion-tarea-interna`: permite, desde el detalle de un ticket interno,
  vincular una tarea propia existente (grilla seleccionable + botón "Vincular") o crear una tarea
  nueva ya vinculada al ticket actual, recargando en ambos casos la grilla de tareas asociadas.

### Modified Capabilities
(ninguna - no se cambia el comportamiento de `misTareas` ni de `detalle_ticket_interno/mensaje-en-hito-sistema`)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/` (`abm/detalleTicketInterno`): agregar 2 controles
    BUTTON nuevos + 1 control de grilla (SELGRID) + 1 modal de selección nuevos; reusar/adaptar el
    modal `#modal-agregar-tarea` (o una copia liviana embebida) para el flujo de tarea nueva.
  - `JK3-ADA/Forms/170421183-misTareas/` (`abm/misTareas`): sin cambios de código - solo referencia
    de patrón (modal de creación de tarea, grilla seleccionable `grillaselectasig`).
- **Tools MCP para el cambio estructural**: `crear_control` (botones, grilla, modal), `crear_evento_control`
  para los eventos CLICK nuevos. Protocolo de `compilar_y_previsualizar` obligatorio al terminar.
- **Cambios de BD**: sin cambios de esquema. Se reusan los procedimientos ya existentes
  `GET_ASIGNACION_DESC`, `UDP_ASIGNACION_JK3`, `SET_ASIGNACION_JK3` y `PROC_GET_TAREAS_ASOCIADAS` -
  ninguno se modifica.
- **Dependencias nuevas a declarar en `dependencias.json`**: `detalleTicketInterno` necesita linkear
  los webservices `GET_ASIGNACION_DESC`, `UDP_ASIGNACION_JK3` y `SET_ASIGNACION_JK3` si no están ya
  declarados (a confirmar/linkear en la fase de apply, con la tabla de confirmación habitual antes de
  linkear).
