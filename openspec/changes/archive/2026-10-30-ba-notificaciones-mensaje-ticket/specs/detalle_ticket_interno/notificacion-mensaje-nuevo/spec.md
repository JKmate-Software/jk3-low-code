## Purpose

Define cuándo y a quién `abm/detalleTicketInterno` (vista admin) notifica, vía socket dirigido, que
un mensaje visible para el cliente fue enviado.

## ADDED Requirements

### Requirement: Notificación dirigida al cliente dueño del ticket, solo en el mensaje visible al cliente
Cuando `enviarMensaje()` (evento `BUTTON_ENVIAR_CLICK`, mensaje con `P_ES_INTERNO: 0`) recibe `OK = 1`
de `PROC_INS_MEN_TICKET_PORTAL`, el formulario SHALL registrar una notificación nueva
(`PROC_INS_NOTIF_MSJ_TICKET`, destinatario `COD_CLIENTE_DESTINO = estadoActual.codClienteTicket`) y
enviarla por `ControlesChat.Send` dirigido (nunca `""` como destino) al canal del cliente dueño del
ticket. `enviarMensajeInterno()` (evento `BUTTON_ENVIAR_INTERNO_CLICK`, nota interna con
`P_ES_INTERNO: 1`) SHALL NOT disparar ninguna notificación.

#### Scenario: Mensaje visible al cliente
- **WHEN** un admin envía un mensaje desde `BUTTON_ENVIAR_CLICK` en un ticket cuyo
  `estadoActual.codClienteTicket` es `501`
- **THEN** se inserta una notificación con `COD_CLIENTE_DESTINO = 501` y se emite
  `ControlesChat.Send` con destino `"C501"` sobre el canal `onNotifMsjTicketRecibido_C501`

#### Scenario: Nota interna no dispara notificación
- **WHEN** un admin envía una nota desde `BUTTON_ENVIAR_INTERNO_CLICK`
- **THEN** no se llama a `PROC_INS_NOTIF_MSJ_TICKET` ni a `ControlesChat.Send`
