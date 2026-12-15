## Purpose

Emite, desde `abm/detalleTicket`, un broadcast genérico y silencioso de "ticket modificado" ante
cambios que afectan visualmente a las grillas de `misTicketsInterno`/`misTickets`, sin persistir
nada en base ni mostrar ningún aviso al usuario que lo recibe.

## ADDED Requirements

### Requirement: Disparo del aviso ante cambios visibles de la grilla
`abm/detalleTicket` SHALL emitir un broadcast por `ControlesChat.Send("", ...)` (destino `""`, mismo
mecanismo ya usado por el indicador "escribiendo" del chat en vivo) con un evento fijo (no scopeado
por `nroTicket`) cada vez que el usuario cambia el estado del ticket o su agenda desde esta pantalla.
El payload SHALL incluir `codReclamo` (el ticket modificado) y `codCliente` (`COD_CLIENTE` del
ticket), sin insertar ninguna fila en `NOTIF_MENSAJE_TICKET` ni mostrar ningún aviso visible
(campanita, `BSNotify`, etc.) al emisor ni a quien lo recibe.

#### Scenario: Cliente cambia el estado de su ticket
- **WHEN** el cliente logueado cambia el estado de un ticket desde `abm/detalleTicket`
- **THEN** se emite el broadcast de "ticket modificado" con `codReclamo` y `codCliente` del ticket,
  sin ningún INSERT en `NOTIF_MENSAJE_TICKET`

#### Scenario: Cliente modifica la agenda del ticket
- **WHEN** el cliente logueado agenda o reagenda un evento asociado al ticket desde
  `abm/detalleTicket`
- **THEN** se emite el mismo broadcast de "ticket modificado"

### Requirement: Sin disparo ante acciones triviales
`abm/detalleTicket` SHALL NOT emitir el broadcast ante un mensaje/comentario simple del chat que no
cambia estado, agenda, ni ningún otro campo visible en la grilla de `misTicketsInterno`/`misTickets`.

#### Scenario: Cliente solo envía un mensaje de chat
- **WHEN** el cliente logueado envía un mensaje de chat en `abm/detalleTicket` sin cambiar estado ni
  agenda
- **THEN** no se emite ningún broadcast de "ticket modificado"
