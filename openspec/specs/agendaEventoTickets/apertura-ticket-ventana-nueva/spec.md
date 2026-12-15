# agendaEventoTickets/apertura-ticket-ventana-nueva Specification

## Purpose

Permite consultar el detalle de un ticket asociado a un evento de la agenda sin perder el estado
(calendario, modal, filtros) de `abm/agendaEventoTickets`.

## Requirements

### Requirement: Apertura del ticket asociado en pestaña nueva
El botón `#btnVerTicket` del modal de evento (`#modalNuevoEvento`) SHALL abrir el detalle del ticket
asociado (`/abm/detalleTicketInterno?nroTicket=<codReclamo>`) en una pestaña o ventana nueva, en vez
de navegar en la pestaña actual.

#### Scenario: Click en "Ver ticket" con un evento que tiene ticket asociado
- **WHEN** un usuario interno (no cliente) abre el modal de un evento con `codReclamo` asociado y hace
  click en `#btnVerTicket`
- **THEN** se abre una pestaña/ventana nueva en `/abm/detalleTicketInterno?nroTicket=<codReclamo>`

#### Scenario: La agenda conserva su estado tras consultar el ticket
- **WHEN** el usuario hace click en `#btnVerTicket` desde el modal de evento
- **THEN** la pestaña de `abm/agendaEventoTickets` permanece sin recargar, con el mismo modal abierto,
  los mismos filtros aplicados y la misma posición del calendario que tenía antes del click
