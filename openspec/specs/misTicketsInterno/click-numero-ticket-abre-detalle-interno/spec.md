# click-numero-ticket-abre-detalle-interno Specification

## Purpose

Permite al usuario interno abrir el detalle interno de un ticket haciendo click directamente sobre
su número en la grilla de misTicketsInterno, sin depender exclusivamente del botón de acciones.

## Requirements

### Requirement: Click en número de ticket abre el detalle interno
La grilla de misTicketsInterno SHALL abrir el detalle interno del ticket (`verTicket(codReclamo)`,
`/abm/detalleTicketInterno?nroTicket=...`) cuando el usuario hace click izquierdo sobre el número
de ticket (`el.COD_RECLAMO`) de una fila, de forma equivalente a clickear el botón de acciones de
esa misma fila.

#### Scenario: Click izquierdo sobre el número de ticket
- **WHEN** el usuario hace click izquierdo sobre el número de ticket (`#T-xxxx`) de una fila de la
  grilla de misTicketsInterno
- **THEN** se abre el mismo detalle interno de ticket que abriría el botón de acciones de esa fila
  (`/abm/detalleTicketInterno?nroTicket=<codReclamo>`)

#### Scenario: Click del medio sobre el número de ticket abre nueva pestaña
- **WHEN** el usuario hace click del medio sobre el número de ticket de una fila de la grilla de
  misTicketsInterno
- **THEN** el detalle interno de ese ticket se abre en una nueva pestaña
  (`abrirTicketNuevaPestana`), igual que al hacer click del medio sobre el botón de acciones de esa
  fila

### Requirement: Número de ticket se muestra como interactivo
El número de ticket renderizado en la grilla de misTicketsInterno SHALL mostrarse con cursor de
puntero para indicar que es clickeable.

#### Scenario: Cursor de puntero sobre el número de ticket
- **WHEN** el usuario posiciona el mouse sobre el número de ticket de una fila de la grilla de
  misTicketsInterno
- **THEN** el cursor cambia a puntero (pointer)
