# agendaEventoTickets/color-evento-ticket-finalizado Specification

## Purpose

Permite distinguir visualmente, en el calendario de `abm/agendaEventoTickets`, los eventos que
corresponden a un ticket ya finalizado del resto de los eventos, sin tener que abrir cada ticket para
conocer su estado.

## Requirements

### Requirement: Color diferenciado para eventos de tickets finalizados

En el calendario de `abm/agendaEventoTickets` (control `CONTROL_CALENDARIO_MODAL`,
`COD_PROCESO_SISTEMA_CONTROL = 170422551`, HTML embebido con FullCalendar), un evento cuya fila en
`EVENTOS` tiene `COD_RECLAMO` distinto de nulo SHALL pintarse con un color distinto al color por
defecto del evento cuando el ticket referenciado por `COD_RECLAMO` está en estado finalizado. El
estado finalizado se resuelve vía el campo de salida `TICKET_FINALIZADO` (`SMALLINT`, 0/1) agregado a
`PROC_GET_EVTOS_X_USUARIO` y `PROC_GET_EVTOS_X_USU_CLIENTE`, y la lógica de pintado vive en la función
`pintarEventos()` del evento de formulario `FORM_SCRIPTS` (`eventos/170421186-FORM_SCRIPTS.js`).

#### Scenario: Evento de un ticket finalizado

- **WHEN** el calendario renderiza un evento cuya fila en `EVENTOS` tiene `COD_RECLAMO` apuntando a un
  ticket en estado finalizado (`TICKET_FINALIZADO = 1`)
- **THEN** el evento se pinta con el color diferenciado definido para tickets finalizados (`#6c757d`),
  en vez del color que tendría por defecto

#### Scenario: Evento de un ticket todavía activo

- **WHEN** el calendario renderiza un evento cuya fila en `EVENTOS` tiene `COD_RECLAMO` apuntando a un
  ticket que NO está en estado finalizado (`TICKET_FINALIZADO = 0`)
- **THEN** el evento conserva el color por defecto, sin aplicar el color diferenciado

#### Scenario: Evento sin ticket asociado

- **WHEN** el calendario renderiza un evento cuya fila en `EVENTOS` tiene `COD_RECLAMO` nulo (no
  proviene de ningún ticket)
- **THEN** el evento conserva el color por defecto, sin aplicar el color diferenciado
