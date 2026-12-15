# misTareas/agendar-evento-tarea Specification

## Purpose

Permite agendar un evento de calendario asociado a una tarea interna directamente desde su
detalle en `abm/misTareas`, replicando la experiencia ya existente para tickets en
`abm/detalleTicketInterno`.

## Requirements

### Requirement: Botón Agendar en el panel de acciones del detalle de tarea

El detalle de una tarea en `abm/misTareas` SHALL mostrar un botón "Agendar" en su panel de
acciones, visible bajo las mismas condiciones razonables que `#btn-ver-agenda` en
`abm/detalleTicketInterno` (oculto cuando la tarea está finalizada/archivada).

#### Scenario: Botón visible en una tarea en curso
- **WHEN** el usuario abre el detalle de una tarea cuyo estado no es finalizado/archivado
- **THEN** el panel de acciones muestra el botón "Agendar"

#### Scenario: Botón oculto en una tarea finalizada
- **WHEN** el usuario abre el detalle de una tarea ya finalizada/archivada
- **THEN** el botón "Agendar" no se muestra

### Requirement: Modal con iframe a agendaEventoTickets scopeado a la tarea

Al hacer click en el botón "Agendar" del detalle de tarea, `abm/misTareas` SHALL abrir una modal
nueva (análoga a `#modal-agenda` de `abm/detalleTicketInterno`) con un iframe cuyo `src` carga
`abm/agendaEventoTickets` en modo embebido (`modoAbm=1`), pasando el identificador de la tarea
actual (`COD_ASIGNACION`) en vez de `nroTicket`.

#### Scenario: Apertura de la modal de agenda desde una tarea
- **WHEN** el usuario hace click en el botón "Agendar" del detalle de la tarea `COD_ASIGNACION_JK3 = X`
- **THEN** se abre la modal con un iframe cuyo `src` apunta a `abm/agendaEventoTickets` con
  `modoAbm=1` y el identificador de tarea `X`

### Requirement: Agendar un ticket desde detalleTicketInterno no cambia

El flujo existente de agendar un evento desde `abm/detalleTicketInterno` (botón
`#btn-ver-agenda`, modal `#modal-agenda`, iframe `#frameAgenda` con `nroTicket`) SHALL seguir
funcionando exactamente igual que antes de este cambio.

#### Scenario: Agendar desde un ticket sin regresión
- **WHEN** el usuario hace click en `#btn-ver-agenda` del detalle de un ticket
- **THEN** se abre la modal con el iframe a `abm/agendaEventoTickets?modoAbm=1&nroTicket={codReclamo}`,
  igual que antes de este cambio
