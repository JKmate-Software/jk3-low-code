## Purpose

Define cuándo y a quién `abm/detalleTicket` (vista cliente) notifica, vía socket dirigido, que el
cliente mandó un mensaje nuevo en un ticket.

## ADDED Requirements

### Requirement: Notificación dirigida al usuario asignado tras enviar un mensaje
Cuando `enviarMensaje()` recibe `OK = 1` de `PROC_INS_MEN_TICKET_PORTAL` y
`estadoActual.codUsuarioAsignado` tiene un valor no nulo, el formulario SHALL registrar una
notificación nueva (`PROC_INS_NOTIF_MSJ_TICKET`, destinatario `COD_USUARIO_DESTINO`) y enviarla por
`ControlesChat.Send` dirigido (nunca `""` como destino) al canal del usuario asignado.

#### Scenario: Ticket con usuario asignado
- **WHEN** el cliente envía un mensaje en un ticket cuyo `estadoActual.codUsuarioAsignado` es
  `17017111`
- **THEN** se inserta una notificación con `COD_USUARIO_DESTINO = 17017111` y se emite
  `ControlesChat.Send` con destino `"U17017111"` sobre el canal `onNotifMsjTicketRecibido_U17017111`

### Requirement: Sin notificación cuando el ticket no tiene usuario asignado
Cuando `estadoActual.codUsuarioAsignado` es `null` al momento de enviar el mensaje, el formulario
SHALL NOT registrar ni emitir ninguna notificación.

#### Scenario: Ticket sin asignar
- **WHEN** el cliente envía un mensaje en un ticket cuyo `estadoActual.codUsuarioAsignado` es `null`
- **THEN** no se llama a `PROC_INS_NOTIF_MSJ_TICKET` ni a `ControlesChat.Send`
