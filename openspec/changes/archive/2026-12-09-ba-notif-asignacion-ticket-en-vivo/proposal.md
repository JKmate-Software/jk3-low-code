**Tarea JKmate:** #7152 -- Notificación de asignación de usuario a ticket no llega en vivo (campanita/BSNotify)

## Why

La notificación de tipo "Ticket asignado" (`TIPO_NOTIF_TICKET`, agregada por el change
`ba-notificaciones-asignacion-agendamiento-ticket`) ya se inserta correctamente del lado del
servidor cuando se asigna un usuario a un ticket (`PROC_INS_MEN_TICKET_PORTAL` dispara
`PROC_INS_NOTIF_MSJ_TICKET` internamente), pero el usuario asignado solo la ve si recarga la
página (F5): ningún punto de alta del lado del cliente emite el aviso en vivo por el canal
SignalR ya existente (`ControlesChat.Send` sobre `onNotifMsjTicketRecibido_U<COD_USUARIO>`). El
diseño de ese change asumió que "el canal en vivo... ya anda para destino usuario interno, no
hace falta tocarlo" -- la revisión de código para esta tarea confirma que esa asunción era
incorrecta para este caso puntual: es el mismo defecto estructural ya corregido para
agendamiento de eventos (tarea #7135, change `ba-notificaciones-campana-portal-tickets`), pero
nunca aplicado a los dos puntos de alta de asignación de ticket.

## What Changes

- En `abm/detalleTicketInterno`, agregar el disparo del aviso en vivo
  (`enviarNotificacionSocketSilenciosa("U" + <usuario asignado>, "onNotifMsjTicketRecibido_U" +
  <usuario asignado>)`, mismo helper ya usado por `notificarMensajeNuevoAUsuario` /
  `notificarPresupuestoAlAsignado`) en los dos handlers que invocan `PROC_INS_MEN_TICKET_PORTAL`
  con `P_COD_USUARIO_DESTINO` informado:
  - `eventos/170421176-17042249-BTN_GUARDAR_INFO_CLICK.js` (modal "Editar información",
    `P_ES_COTIZACION_INTERNA` implícito en `0`).
  - `eventos/170421176-FORM_SCRIPTS.js`, función `enviarCotizacionInterna()`
    (`P_ES_COTIZACION_INTERNA = 1`).
- En ambos casos, omitir el aviso cuando el usuario asignado coincide con quien ejecuta la acción
  (autoasignación) -- mismo criterio que ya aplican `notificarMensajeNuevoAUsuario` /
  `notificarPresupuestoAlAsignado` en este mismo archivo.
- No se toca ningún stored procedure: el INSERT en `NOTIF_MENSAJE_TICKET` y la condición de
  "destino distinto del anterior" ya los resuelve `PROC_INS_MEN_TICKET_PORTAL` server-side (change
  `ba-notificaciones-asignacion-agendamiento-ticket`); esto solo agrega el push SignalR que faltó
  en esa implementación. No se toca `ControlesChat`, la campanita, ni la grilla de notificaciones
  -- el mecanismo de recepción/BSNotify de alarma ya es genérico a cualquier `TIPO_NOTIF`
  (`notificaciones/encabezado-estandar-y-recarga-en-vivo`, `portal_de_tickets/campana-notificaciones`).

## Capabilities

### Modified Capabilities
- `detalle_ticket_interno/notificacion-ticket-asignado-desarrollador`: agrega el requisito de que,
  además de registrarse en `NOTIF_MENSAJE_TICKET`, la asignación emita el aviso en vivo por el
  canal SignalR ya existente, para que el usuario asignado la vea sin necesidad de F5.

## Impact

- **Código/formulario afectado** (`JK3-ADA/Forms/170421176-detalleTicketInterno/`):
  - `eventos/170421176-17042249-BTN_GUARDAR_INFO_CLICK.js` (evento de control ya existente --
    edición directa del `.js`, sin tocar `form.json`).
  - `eventos/170421176-FORM_SCRIPTS.js`, función `enviarCotizacionInterna()` (ídem).
- **Tools MCP para el cambio estructural**: ninguna -- no hay control/columna de grilla nueva, solo
  edición de código JS de eventos ya existentes.
- **Cambios de BD**: ninguno (sin ALTER/CREATE/INSERT) -- el insert en `NOTIF_MENSAJE_TICKET` ya lo
  resuelve `PROC_INS_MEN_TICKET_PORTAL` desde el change anterior.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna.
- **Fuera de alcance**: `abm/detalleTicket` (vista del cliente) no tiene acción de reasignar
  usuario -- solo lee `codUsuarioAsignado` ya resuelto, no llama `PROC_INS_MEN_TICKET_PORTAL` con
  `P_COD_USUARIO_DESTINO` nuevo. No requiere cambios.
