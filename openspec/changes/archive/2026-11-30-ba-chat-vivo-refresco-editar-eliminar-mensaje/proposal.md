**Tarea JKmate:** #7007 -- Chat en vivo: editar/eliminar mensaje no refresca la otra pestaña (detalleTicketInterno)

## Why

En `abm/detalleTicketInterno`, editar o eliminar un mensaje del chat en vivo no se refleja en otras
pestañas que tengan el mismo ticket abierto, a diferencia de enviar/responder un mensaje (que sí
dispara el refresco remoto vía broadcast). Esto genera que un admin vea un mensaje ya editado o
eliminado por otro admin como si siguiera vigente, hasta que recarga la página manualmente.

## What Changes

- Al editar un mensaje exitosamente en `detalleTicketInterno`, emitir el mismo broadcast silencioso
  (`chatTicketEnviarSilencioso`) que ya usan el envío de mensaje nuevo y el segundo broadcast de
  adjuntos, sobre el canal `onMensajeTicketRecibido_<codReclamo>`.
- Al eliminar un mensaje exitosamente en `detalleTicketInterno`, emitir el mismo broadcast.
- En ambos casos, el emisor sigue ignorando el eco de su propio broadcast (mismo criterio de `desde`
  propio ya usado para mensajes nuevos).
- No se modifica el contrato de `PROC_DEL_MEN_TICKET_PORTAL` ni de `PROC_EDITAR_MENSAJE_TICKET`.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `detalle_ticket_interno/chat-en-vivo-mensajes`: el requirement "Refresco en vivo al recibir un
  mensaje nuevo en el ticket, para cualquier admin" se extiende -- el canal
  `onMensajeTicketRecibido_<codReclamo>` ahora también recibe un broadcast cuando un admin edita o
  elimina un mensaje exitosamente (no solo al enviar uno nuevo o terminar de subir un adjunto), y
  cualquier otra pestaña con el ticket abierto debe reaccionar ejecutando `recargarMensajes()` igual
  que para los demás eventos de este canal.

## Impact

- Código/formulario afectado: `abm/detalleTicketInterno` (170421176), archivo de evento
  `eventos/170421176-17042354-CONTROL_FORM_17042354_CLICK.js` (ramas `eliminar` y `editar` del click
  handler).
- Tools MCP: ninguna -- es una modificación de código JS de un evento ya existente, se edita
  directamente el `.js` (sin pasar por `crear_evento_control`), pero igual requiere
  `compilar_y_previsualizar` después del cambio.
- Cambios de BD: sin cambios de esquema -- no se toca `PROC_DEL_MEN_TICKET_PORTAL` ni
  `PROC_EDITAR_MENSAJE_TICKET`.
- Dependencias nuevas: ninguna -- reutiliza el helper `chatTicketEnviarSilencioso()` ya definido en
  `170421176-FORM_SCRIPTS.js` y el canal `window.chatTicketEventoMensaje` ya declarado.
