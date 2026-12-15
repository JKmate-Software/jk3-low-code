# notificacion-presupuesto-resuelto Specification

## Purpose

Define cuándo y a quién `abm/detalleTicket` (vista cliente) notifica, vía notificación dirigida, que
un presupuesto del ticket fue aprobado o rechazado por el cliente.

## Requirements

### Requirement: Notificación al usuario asignado cuando el cliente aprueba o rechaza un presupuesto
Cuando `PROC_APR_PRES_TICKET_PORTAL` o `PROC_RECH_PRES_TICKET_PORTAL` retorna `OK = 1` desde
`detalleTicket`, el formulario SHALL registrar una notificación dirigida al usuario ASIGNADO del
ticket (`COD_USUARIO_DESTINO = estadoActual.codUsuarioAsignado`) de tipo "presupuesto aprobado"
(`TIPO_NOTIF = 3`) o "presupuesto rechazado" (`TIPO_NOTIF = 4`) según corresponda, y enviarla por
`ControlesChat.Send` dirigido al canal `onNotifMsjTicketRecibido_U<codUsuarioAsignado>` del usuario
asignado.

#### Scenario: Cliente aprueba un presupuesto
- **WHEN** el cliente aprueba un presupuesto (`PROC_APR_PRES_TICKET_PORTAL` retorna `OK = 1`) en un
  ticket cuyo usuario asignado es `17017111`
- **THEN** se inserta una notificación `TIPO_NOTIF = 3` con `COD_USUARIO_DESTINO = 17017111` y se
  emite `ControlesChat.Send` con destino `"U17017111"`

#### Scenario: Cliente rechaza un presupuesto
- **WHEN** el cliente rechaza un presupuesto (`PROC_RECH_PRES_TICKET_PORTAL` retorna `OK = 1`) en un
  ticket cuyo usuario asignado es `17017111`
- **THEN** se inserta una notificación `TIPO_NOTIF = 4` con `COD_USUARIO_DESTINO = 17017111` y se
  emite `ControlesChat.Send` con destino `"U17017111"`
