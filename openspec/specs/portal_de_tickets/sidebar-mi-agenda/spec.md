# portal_de_tickets / sidebar-mi-agenda Specification

## Purpose

Da al cliente y al admin un acceso directo a la agenda de eventos desde el sidebar del Portal de
Tickets, sin necesidad de conocer la URL de memoria.

## Requirements

### Requirement: Ítem "Mi agenda" visible para todos los roles
El sidebar del Portal de Tickets SHALL mostrar un ítem "Mi agenda" que navegue a
`/abm/agendaEvento`, visible tanto cuando `esAdmin` es `true` como cuando es `false`.

#### Scenario: usuario admin
- **WHEN** un usuario con `esAdmin = true` abre el Portal de Tickets
- **THEN** ve en el sidebar un ítem "Mi agenda" con link a `/abm/agendaEvento`

#### Scenario: usuario cliente
- **WHEN** un usuario con `esAdmin = false` abre el Portal de Tickets
- **THEN** ve en el sidebar un ítem "Mi agenda" con link a `/abm/agendaEvento`
