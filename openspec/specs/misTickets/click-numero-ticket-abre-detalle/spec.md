# click-numero-ticket-abre-detalle Specification

## Purpose

Permite al usuario abrir el detalle de un ticket haciendo click directamente sobre su número en
la grilla de misTickets, sin depender exclusivamente del botón de acciones.

## Requirements

### Requirement: Click en número de ticket abre el detalle
La grilla de misTickets SHALL abrir el detalle del ticket (`verTicket(codReclamo)`,
`/abm/detalleTicket?nroTicket=...`) cuando el usuario hace click izquierdo sobre el número de
ticket (`el.COD_RECLAMO`) de una fila, de forma equivalente a clickear el botón de acciones de esa
misma fila.

#### Scenario: Click izquierdo sobre el número de ticket
- **WHEN** el usuario hace click izquierdo sobre el número de ticket (`#T-xxxx`) de una fila de la
  grilla de misTickets
- **THEN** se abre el mismo detalle de ticket que abriría el botón de acciones de esa fila
  (`/abm/detalleTicket?nroTicket=<codReclamo>`)

#### Scenario: Click del medio sobre el número de ticket abre nueva pestaña
- **WHEN** el usuario hace click del medio sobre el número de ticket de una fila de la grilla de
  misTickets
- **THEN** el detalle de ese ticket se abre en una nueva pestaña (`abrirTicketNuevaPestana`), igual
  que al hacer click del medio sobre el botón de acciones de esa fila

### Requirement: Número de ticket se muestra como interactivo
El número de ticket renderizado en la grilla de misTickets SHALL mostrarse con cursor de puntero
para indicar que es clickeable.

#### Scenario: Cursor de puntero sobre el número de ticket
- **WHEN** el usuario posiciona el mouse sobre el número de ticket de una fila de la grilla de
  misTickets
- **THEN** el cursor cambia a puntero (pointer)
