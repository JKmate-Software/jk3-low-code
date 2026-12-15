## Purpose

Permite distinguir visualmente, en el calendario de `abm/agendaEventoTickets`, los eventos que
corresponden a un ticket ya finalizado del resto de los eventos, sin tener que abrir cada ticket para
conocer su estado.

## ADDED Requirements

### Requirement: Color diferenciado para eventos de tickets finalizados

En el calendario de `abm/agendaEventoTickets`, un evento cuya fila en `EVENTOS` tiene `COD_RECLAMO`
distinto de nulo SHALL pintarse con un color distinto al color por defecto del evento cuando el ticket
referenciado por `COD_RECLAMO` está en estado finalizado.

#### Scenario: Evento de un ticket finalizado

- **WHEN** el calendario renderiza un evento cuya fila en `EVENTOS` tiene `COD_RECLAMO` apuntando a un
  ticket en estado finalizado
- **THEN** el evento se pinta con el color diferenciado definido para tickets finalizados, en vez del
  color que tendría por defecto

#### Scenario: Evento de un ticket todavía activo

- **WHEN** el calendario renderiza un evento cuya fila en `EVENTOS` tiene `COD_RECLAMO` apuntando a un
  ticket que NO está en estado finalizado
- **THEN** el evento conserva el color por defecto, sin aplicar el color diferenciado

#### Scenario: Evento sin ticket asociado

- **WHEN** el calendario renderiza un evento cuya fila en `EVENTOS` tiene `COD_RECLAMO` nulo (no
  proviene de ningún ticket)
- **THEN** el evento conserva el color por defecto, sin aplicar el color diferenciado
