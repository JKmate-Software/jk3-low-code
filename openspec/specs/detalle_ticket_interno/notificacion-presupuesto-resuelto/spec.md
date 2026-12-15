# notificacion-presupuesto-resuelto Specification

## Purpose

Define cuándo y a quién `abm/detalleTicketInterno` (vista admin) notifica, vía notificación dirigida,
que un presupuesto del ticket fue aprobado o rechazado por un admin.

## Requirements

### Requirement: Notificación al usuario asignado cuando un admin aprueba o rechaza un presupuesto
Cuando `PROC_APR_PRES_TICKET_PORTAL` o `PROC_RECH_PRES_TICKET_PORTAL` retorna `OK = 1` desde
`detalleTicketInterno`, el formulario SHALL registrar una notificación dirigida al usuario ASIGNADO
del ticket (`COD_USUARIO_DESTINO = estadoActual.codUsuarioAsignado`) de tipo "presupuesto aprobado"
(`TIPO_NOTIF = 3`) o "presupuesto rechazado" (`TIPO_NOTIF = 4`) según corresponda, y enviarla por
`ControlesChat.Send` dirigido al canal `onNotifMsjTicketRecibido_U<codUsuarioAsignado>` del usuario
asignado.

#### Scenario: Admin aprueba un presupuesto
- **WHEN** un admin aprueba un presupuesto (`PROC_APR_PRES_TICKET_PORTAL` retorna `OK = 1`) en un
  ticket cuyo usuario asignado es `17017111`
- **THEN** se inserta una notificación `TIPO_NOTIF = 3` con `COD_USUARIO_DESTINO = 17017111` y se
  emite `ControlesChat.Send` con destino `"U17017111"`

#### Scenario: Admin rechaza un presupuesto
- **WHEN** un admin rechaza un presupuesto (`PROC_RECH_PRES_TICKET_PORTAL` retorna `OK = 1`) en un
  ticket cuyo usuario asignado es `17017111`
- **THEN** se inserta una notificación `TIPO_NOTIF = 4` con `COD_USUARIO_DESTINO = 17017111` y se
  emite `ControlesChat.Send` con destino `"U17017111"`
