## Purpose

Emite, desde `abm/detalleTicketInterno`, el mismo broadcast genérico y silencioso de "ticket
modificado" que `detalle_ticket/aviso-recarga-grilla-tickets`, para que la modificación de un ticket
por un usuario interno también dispare la recarga en vivo de `misTicketsInterno`/`misTickets`.

## ADDED Requirements

### Requirement: Disparo del aviso ante cambios visibles de la grilla
`abm/detalleTicketInterno` SHALL emitir un broadcast por `ControlesChat.Send("", ...)` (destino `""`,
mismo mecanismo ya usado por el chat en vivo de este formulario) con el mismo evento fijo que emite
`detalleTicket`, cada vez que un usuario interno cambia el estado del ticket, su agenda, u otro campo
relevante que afecte visualmente a la grilla (no instrumentado campo por campo -- un disparo
genérico de "ticket modificado" alcanza). El payload SHALL incluir `codReclamo` y `codCliente`, sin
insertar ninguna fila en `NOTIF_MENSAJE_TICKET` ni mostrar ningún aviso visible. El aviso SHALL
emitirse sin importar si el usuario que modifica el ticket es o no el asignado.

#### Scenario: Usuario interno cambia el estado de un ticket no asignado a él
- **WHEN** un usuario interno, no asignado al ticket, cambia su estado desde
  `abm/detalleTicketInterno`
- **THEN** se emite el broadcast de "ticket modificado" con `codReclamo` y `codCliente` del ticket

#### Scenario: Usuario interno modifica la agenda del ticket
- **WHEN** un usuario interno agenda o reagenda un evento asociado al ticket desde
  `abm/detalleTicketInterno`
- **THEN** se emite el mismo broadcast de "ticket modificado"

### Requirement: Sin disparo ante acciones triviales
`abm/detalleTicketInterno` SHALL NOT emitir el broadcast ante un mensaje/comentario simple que no
cambia estado, agenda, ni ningún otro campo visible en la grilla de `misTicketsInterno`/`misTickets`.

#### Scenario: Usuario interno solo responde un mensaje
- **WHEN** un usuario interno envía un mensaje/comentario en `abm/detalleTicketInterno` sin cambiar
  estado ni agenda
- **THEN** no se emite ningún broadcast de "ticket modificado"
