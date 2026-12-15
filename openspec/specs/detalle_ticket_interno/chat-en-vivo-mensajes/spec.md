# chat-en-vivo-mensajes Specification

## Purpose

Define cómo `abm/detalleTicketInterno` (vista admin) reacciona en vivo, sin recargar la página, al
recibir por `ControlesChat.ReSend` un mensaje nuevo o el indicador de "usuario escribiendo" sobre un
canal broadcast compartido por ticket -- de forma que CUALQUIER admin que tenga el ticket abierto se
entere, no solo el usuario asignado.

## Requirements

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

Si el mensaje que originó el broadcast tenía adjunto(s), el emisor SHALL incluir en el payload de ese
primer broadcast el `COD_MENSAJE_CLIENTE` del mensaje y la cantidad de adjuntos pendientes de subir
(contados sobre la grilla de carga del emisor antes de iniciar la subida), igual que en
`detalle_ticket/chat-en-vivo-mensajes`. Al recibir un primer broadcast con adjuntos pendientes
declarados, `abm/detalleTicketInterno` SHALL mostrar el bloque de adjunto con el mismo indicador de
carga (`loader-carga-primary`) que ya usa la carga inicial del chat para esa posición del mensaje,
aunque `PROC_GET_HITOS_TICKET_PORTAL` todavía devuelva `ADJUNTOS = 0` para ese `COD_MENSAJE_CLIENTE`.

El emisor SHALL emitir un segundo broadcast sobre el mismo canal `onMensajeTicketRecibido_<codReclamo>`
recién cuando el/los adjunto(s) terminaron de subirse y guardarse -- no en el momento de enviar el
mensaje, igual que en `detalle_ticket/chat-en-vivo-mensajes`. Cada vez que `abm/detalleTicketInterno`
recibe un broadcast de este canal (sea el primero, de texto, o este segundo, de adjuntos ya guardados)
SHALL volver a ejecutar `recargarMensajes()`, de forma que el bloque de adjunto pendiente se reemplace
por el adjunto ya resuelto apenas esté disponible, sin esperar a un F5.

Editar o eliminar un mensaje exitosamente (callback de éxito de `PROC_EDITAR_MENSAJE_TICKET` o
`PROC_DEL_MEN_TICKET_PORTAL`, en `170421176-17042354-CONTROL_FORM_17042354_CLICK.js`) SHALL también
emitir un broadcast silencioso sobre `onMensajeTicketRecibido_<codReclamo>` (vía
`chatTicketEnviarSilencioso(JSON.stringify({ desde: window.chatTicketDesde }),
window.chatTicketEventoMensaje)`), igual que el envío de un mensaje nuevo. Cualquier otra pestaña con
el mismo ticket abierto SHALL reaccionar a ese broadcast ejecutando `recargarMensajes()`, con el mismo
criterio de "eco ignorado" por `desde` propio que ya aplica al resto de este canal -- el propio emisor
no debe disparar su propia recarga por este broadcast.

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

#### Scenario: Mensaje con un adjunto, recibido en vivo en otra pestaña (cliente envía)
- **WHEN** desde `detalleTicket` el cliente envía un mensaje con un adjunto sobre el ticket 123 (la
  subida tarda varios segundos), y un admin tiene `abm/detalleTicketInterno` abierto sobre ese mismo
  ticket
- **THEN** al llegar el primer broadcast (con `COD_MENSAJE_CLIENTE` y 1 adjunto pendiente declarados en
  el payload) el texto del mensaje aparece de inmediato junto con el bloque de adjunto mostrando el
  spinner, aunque `PROC_GET_HITOS_TICKET_PORTAL` todavía reporte `ADJUNTOS = 0` para ese mensaje, y al
  llegar el segundo broadcast (emitido una vez que el adjunto terminó de subirse) el bloque se reemplaza
  por el adjunto ya renderizado, sin que el admin necesite hacer F5

#### Scenario: Mensaje con varios adjuntos, resueltos todos antes del segundo broadcast
- **WHEN** el mensaje recibido en vivo tiene más de un adjunto
- **THEN** el primer broadcast declara la cantidad total de adjuntos pendientes, el segundo broadcast
  se emite solo después de que todos terminaron de guardarse, y `recargarMensajes()` en la pestaña
  receptora los resuelve a todos en esa misma recarga

#### Scenario: Mensaje sin adjuntos no dispara un segundo broadcast
- **WHEN** el mensaje enviado no tiene ningún adjunto cargado
- **THEN** el primer broadcast no declara ningún adjunto pendiente, no se renderiza ningún bloque de
  adjunto, y no se emite ningún segundo broadcast sobre `onMensajeTicketRecibido_<codReclamo>` -- el
  primero ya es suficiente, porque no hay ningún adjunto pendiente de resolver

#### Scenario: Admin A edita un mensaje propio, Admin B lo ve reflejado sin F5
- **WHEN** Admin A y Admin B tienen el mismo ticket abierto en `detalleTicketInterno`, y Admin A edita
  exitosamente un mensaje propio (rama `editar` del click handler, tras el éxito de
  `PROC_EDITAR_MENSAJE_TICKET`)
- **THEN** se emite un broadcast silencioso sobre `onMensajeTicketRecibido_<codReclamo>`, Admin B ve el
  mensaje editado reflejado tras ejecutar `recargarMensajes()` sin recargar la página, y Admin A no
  duplica su propia recarga por el eco de ese broadcast

#### Scenario: Admin A elimina un mensaje propio, Admin B lo ve reflejado sin F5
- **WHEN** Admin A y Admin B tienen el mismo ticket abierto en `detalleTicketInterno`, y Admin A elimina
  exitosamente un mensaje propio (rama `eliminar` del click handler, tras el éxito de
  `PROC_DEL_MEN_TICKET_PORTAL`)
- **THEN** se emite un broadcast silencioso sobre `onMensajeTicketRecibido_<codReclamo>`, Admin B ve el
  mensaje eliminado reflejado tras ejecutar `recargarMensajes()` sin recargar la página, y Admin A no
  duplica su propia recarga por el eco de ese broadcast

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
