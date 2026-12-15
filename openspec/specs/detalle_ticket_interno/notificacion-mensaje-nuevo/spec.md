# notificacion-mensaje-nuevo Specification

## Purpose

Define cuándo y a quién `abm/detalleTicketInterno` (vista admin) notifica, vía socket dirigido, que
un mensaje visible para el cliente fue enviado.

## Requirements

### Requirement: Notificación dirigida al cliente dueño del ticket, solo en el mensaje visible al cliente
Cuando `enviarMensaje()` (evento `BUTTON_ENVIAR_CLICK`, mensaje con `P_ES_INTERNO: 0`) recibe `OK = 1`
de `PROC_INS_MEN_TICKET_PORTAL`, el formulario SHALL registrar una notificación nueva
(`PROC_INS_NOTIF_MSJ_TICKET`, destinatario `COD_CLIENTE_DESTINO = estadoActual.codClienteTicket`) y
enviarla por `ControlesChat.Send` dirigido (nunca `""` como destino) al canal del cliente dueño del
ticket, sin chequear presencia previa del destinatario (el chequeo de "chat en vivo abierto" antes
del insert se descartó por poco confiable en pruebas en vivo — ver el requerimiento de auto-marcado,
que es la vía real para que no quede pendiente una notificación de un ticket que el destinatario ya
está viendo). `enviarMensajeInterno()` (evento `BUTTON_ENVIAR_INTERNO_CLICK`, nota interna con
`P_ES_INTERNO: 1`) SHALL NOT disparar ninguna notificación. Si `ControlesChat.Send` falla porque el
cliente destino no está conectado, `enviarNotificacionSocketSilenciosa()` SHALL NOT mostrar ningún
aviso visible al usuario (BSAlert o similar) -- es un estado esperado, no un error.

#### Scenario: Mensaje visible al cliente
- **WHEN** un admin envía un mensaje desde `BUTTON_ENVIAR_CLICK` en un ticket cuyo
  `estadoActual.codClienteTicket` es `501`
- **THEN** se inserta una notificación con `COD_CLIENTE_DESTINO = 501` y se emite
  `ControlesChat.Send` con destino `"C501"` sobre el canal `onNotifMsjTicketRecibido_C501`, sin
  chequear si ese cliente tiene el ticket abierto

#### Scenario: Nota interna no dispara notificación
- **WHEN** un admin envía una nota desde `BUTTON_ENVIAR_INTERNO_CLICK`
- **THEN** no se llama a `PROC_INS_NOTIF_MSJ_TICKET` ni a `ControlesChat.Send`

#### Scenario: Cliente no conectado no muestra error
- **WHEN** un admin envía un mensaje visible al cliente `501`, que no tiene ninguna conexión SignalR
  activa, y `ControlesChat.Send` rechaza el envío por "No existe destinatario de SignalR"
- **THEN** `enviarNotificacionSocketSilenciosa()` no muestra ningún aviso visible al usuario

### Requirement: Al entrar al ticket, o recibir un evento en vivo de ese ticket, se marcan como vistas todas sus notificaciones pendientes, de cualquier tipo
Al cargar `FORM_onLoad`, al recibir el broadcast de mensaje en vivo (`chatTicketEventoMensaje`) de ese
mismo ticket, o al recibir cualquier notificación nueva propia por el socket mientras la página del
ticket sigue abierta (`window.alRecibirNotificacionPropia`, enganchado en
`reconectarCampanaNotificaciones()` de `plantilla.js`), el formulario SHALL consultar
`PROC_LIST_NOTIF_MSJ_TICKET` para el usuario admin actual (`COD_USUARIO_DESTINO`), filtrar del lado
del cliente las notificaciones pendientes de CUALQUIER `TIPO_NOTIF` (mensaje nuevo, cambio de estado,
presupuesto aprobado/rechazado) cuyo `COD_RECLAMO` coincida con el ticket que se está viendo, y
llamar `PROC_MARCAR_VISTA_NOTIF_TICKET` por cada `COD_NOTIF_MENSAJE_TICKET` encontrado. El formulario
SHALL NOT marcar notificaciones de otros tickets. Dos disparadores de este auto-marcado que lleguen
casi simultáneos en la misma pestaña SHALL NOT ejecutar pasadas superpuestas contra el mismo registro
(reentrancy guard `window.__autoMarcadoNotifEnCurso`, evita un deadlock de Firebird reproducido en
pruebas en vivo) -- un disparador que llega mientras otra pasada está en curso se descarta pero
agenda un reintento único para cuando esa pasada termine.

#### Scenario: Entrar al ticket con notificaciones pendientes propias de distintos tipos
- **WHEN** un admin abre `detalleTicketInterno` del ticket #123 y tiene pendientes una notificación
  de "mensaje nuevo" y una de "cambio de estado" de ese ticket destinadas a él
- **THEN** ambas se marcan como vistas (`PROC_MARCAR_VISTA_NOTIF_TICKET`) al cargar el formulario

#### Scenario: Entrar al ticket no afecta notificaciones de otro ticket
- **WHEN** un admin abre `detalleTicketInterno` del ticket #123 y tiene una notificación pendiente
  del ticket #456
- **THEN** la notificación del ticket #456 sigue pendiente

#### Scenario: Mensaje en vivo del mismo ticket dispara el auto-marcado sin recargar
- **WHEN** un admin tiene `detalleTicketInterno` del ticket #123 abierto y llega el broadcast
  `chatTicketEventoMensaje` de ese mismo ticket
- **THEN** se dispara el auto-marcado para el ticket #123 sin que el usuario recargue la página
