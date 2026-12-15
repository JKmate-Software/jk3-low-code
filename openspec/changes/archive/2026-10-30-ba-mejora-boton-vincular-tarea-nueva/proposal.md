**Tarea JKmate:** #6459 -- Mejora botón "Vincular tarea nueva"

## Why

Hoy el botón "vincular tarea nueva" de `detalleTicketInterno` abre el modal de creación de tarea
completamente vacío (solo con el ticket asociado oculto y precargado, según
`vinculacion-tarea-interna`). Eso no aporta ninguna ventaja frente a crear la tarea desde cero en
`misTareas` y volver a vincularla a mano: el desarrollador tiene que retipear el nombre, la
descripción, la prioridad y, si corresponde, reasignarla. Precargando esos campos con los datos que
el ticket ya tiene, crear la tarea queda en un solo click + guardar.

## What Changes

- El modal de "vincular tarea nueva" en `detalleTicketInterno` precarga, al abrirse:
  - **Nombre**: `[Ticket: <NRO_TICKET>] <TITULO del ticket>`.
  - **Descripción**: `PEDIDO_NORMALIZADO` del ticket; si está vacío, el primer mensaje del ticket.
  - **Prioridad**: la `PRIORIDAD` textual del ticket (`RECLAMOS.PRIORIDAD`) convertida a la escala
    numérica de `ASIGNACION_JK3.PRIORIDAD` (1-5) según la tabla de equivalencia definida en
    `design.md` -- las escalas no coinciden (ticket es texto de 6 valores, tarea es numérico 1-5),
    confirmado contra la estructura real de ambas tablas.
  - **Desarrollador**: el usuario asignado al ticket (`COD_USUARIO_DESTINO` de
    `DET_RECLAMOS_USUARIOS`, el registro de asignación vigente del ticket). Si el ticket no tiene
    usuario asignado, el campo queda vacío para elección manual (sin cambios respecto al
    comportamiento por defecto del modal).
- Todos los campos precargados siguen siendo editables antes de guardar -- no se agrega ninguna
  validación ni bloqueo nuevo.
- El resto del flujo (ticket asociado oculto y fijado, alta vía `SET_ASIGNACION_JK3`, recarga de
  `GRID_TAREAS`) no cambia.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `detalle_ticket_interno/vinculacion-tarea-interna`: el Requirement "Vincular tarea nueva desde
  detalleTicketInterno" pasa de abrir el modal vacío a abrirlo con nombre/descripción/prioridad/
  desarrollador precargados desde los datos del ticket actual.

## Impact

- **Código/formulario afectado**: `detalleTicketInterno` (`170421176`) -- evento(s) JS del botón
  "vincular tarea nueva" / apertura del modal clonado de `#modal-agregar-tarea` (no está checked out
  en esta instancia de desarrollo; se toma en inspección recién en la fase de apply).
- **Tools MCP para el cambio estructural**: ninguna -- no se agregan/quitan controles ni columnas de
  grilla, solo se modifica el JS de un evento ya existente (edición directa del `.js`, igual se debe
  compilar con `compilar_y_previsualizar` después).
- **Cambios de BD**: sin cambios de esquema -- se leen campos ya existentes (`RECLAMOS.TITULO`,
  `RECLAMOS.PEDIDO_NORMALIZADO`, `RECLAMOS.PRIORIDAD`, `DET_RECLAMOS_USUARIOS.COD_USUARIO_DESTINO`) y
  se arma el payload de `SET_ASIGNACION_JK3` ya existente con esos valores. No se crea ningún SP ni
  tabla nueva.
- **Dependencias nuevas a declarar en `dependencias.json`**: a confirmar en la fase de apply contra
  el `dependencias.json` real de `detalleTicketInterno` una vez tomado en inspección -- el
  webservice/procedure que exponga `DET_RECLAMOS_USUARIOS` (o el que ya use la pantalla para traer el
  usuario asignado al ticket) puede no estar linkeado todavía si hoy no se consume en esta pantalla.
