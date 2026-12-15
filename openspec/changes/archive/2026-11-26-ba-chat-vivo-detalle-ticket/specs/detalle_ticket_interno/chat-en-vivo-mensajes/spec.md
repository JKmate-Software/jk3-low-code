## Purpose

Define cómo `abm/detalleTicketInterno` (vista admin) reacciona en vivo, sin recargar la página, al
recibir por `ControlesChat.ReSend` un mensaje nuevo o el indicador de "usuario escribiendo" sobre un
canal broadcast compartido por ticket -- de forma que CUALQUIER admin que tenga el ticket abierto se
entere, no solo el usuario asignado.

## ADDED Requirements

### Requirement: Refresco en vivo al recibir un mensaje nuevo en el ticket, para cualquier admin
`abm/detalleTicketInterno` SHALL suscribirse por `ControlesChat.ReSend` al canal broadcast
`onMensajeTicketRecibido_<codReclamo>` (el mismo canal que usa `abm/detalleTicket`, ver capability
`detalle_ticket/chat-en-vivo-mensajes`) -- no un canal dirigido al usuario asignado. Al recibir en ese
canal un mensaje cuyo campo `desde` no coincide con la identidad propia (`"U" + COD_USUARIO` del admin
logueado), el formulario SHALL ejecutar `recargarMensajes()`, `recargarInfoTicket()`,
`recargarPresupuesto()`, `actualizarContadorAdjuntos()`, `recargarInformacionAgenda()` y
`recargarTareas()` sin que el usuario recargue la página. Esto SHALL funcionar para cualquier admin que
tenga este ticket abierto, esté o no asignado a él, a diferencia del mecanismo de notificación dirigida
usado para el badge de la campana (ver capability `notificacion-mensaje-nuevo`), que sigue siendo
exclusivo del usuario asignado.

#### Scenario: Mensaje nuevo del cliente, visto por el admin asignado
- **WHEN** llega por `ControlesChat.ReSend` en `onMensajeTicketRecibido_123` un mensaje con
  `desde: "C501"` (el cliente dueño del ticket)
- **THEN** se ejecutan las funciones de recarga de chat, adjuntos, info de ticket, agenda y tareas sin
  ningún F5

#### Scenario: Mensaje nuevo visto por un admin NO asignado que tiene el ticket abierto
- **WHEN** un segundo admin (no asignado al ticket) tiene `detalleTicketInterno` abierto sobre el
  mismo ticket y llega un mensaje nuevo por `onMensajeTicketRecibido_123`
- **THEN** ese segundo admin también ve el chat refrescado sin F5, aunque la notificación dirigida de
  la campana no le llegue a él

#### Scenario: Eco del propio envío ignorado
- **WHEN** llega por `ControlesChat.ReSend` en `onMensajeTicketRecibido_123` un mensaje con
  `desde: "U17017111"` y el admin logueado en esta sesión es `COD_USUARIO = 17017111`
- **THEN** no se ejecuta ninguna función de recarga

### Requirement: Indicador de "usuario escribiendo" con avatar, por ticket
Mientras el cliente (o cualquier otro admin) está escribiendo en el ticket, `abm/detalleTicketInterno`
SHALL mostrar un indicador de "escribiendo" con un avatar circular (iniciales + color de perfil propio
vía `PROC_GET_USUARIOS_COLOR_PERFIL` para admins) y el `NOMBRE` (no `ALIAS`) de quien tipea, emitido
con el mismo throttle (~600ms) que usa `abm/pruebaAdjuntos?nroTicket` sobre el canal broadcast
`onEscribiendoTicketRecibido_<codReclamo>`, y SHALL ocultarlo al perder el foco del campo de mensaje o
al enviarse un mensaje. El indicador SHALL soportar más de un "escribiendo" simultáneo (acumulando una
lista de activos, mostrando el primero más un contador "+N" de los demás).

#### Scenario: Indicador aparece mientras el cliente escribe
- **WHEN** el cliente tipea en el campo de mensaje de `detalleTicket` sobre el mismo ticket
- **THEN** `abm/detalleTicketInterno` muestra el indicador de "escribiendo" (avatar + `NOMBRE`) dentro
  de los ~600ms

#### Scenario: Indicador desaparece al enviar o perder foco
- **WHEN** el cliente envía el mensaje o saca el foco del campo de texto
- **THEN** el cliente deja de aparecer en la lista de activos, y si no queda nadie más escribiendo el
  indicador deja de mostrarse en `abm/detalleTicketInterno`

### Requirement: Los Send() de broadcast nunca muestran un error visible
Todo `ControlesChat.Send()` emitido para el chat en vivo o el indicador de "escribiendo" SHALL pasar
por un wrapper silencioso (try/catch + `.catch()`) que nunca muestre un `BSAlert`/aviso visible al
usuario, incluso si la conexión SignalR todavía no está lista. El wrapper SHALL además garantizar que
el resto del callback donde se invoca sigue ejecutándose aunque el `Send()` falle.

#### Scenario: Send() falla por conexión no lista, sin cortar el resto del callback
- **WHEN** un admin envía un mensaje inmediatamente después de cargar la página, antes de que
  `ControlesChat.Conectar()` haya terminado, y el `Send()` del broadcast de mensaje tira una excepción
- **THEN** no se muestra ningún error visible, y el resto del callback de éxito (guardado de adjuntos,
  notificaciones dirigidas al cliente y/o usuario asignado) se ejecuta igual
