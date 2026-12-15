# agenda_evento_tickets/evento-interno Specification

## Purpose

Permite marcar un evento agendado desde un ticket como interno, para no notificar al cliente cuando
la reunión/tarea no le corresponde ser informada.

## Requirements

### Requirement: El modal de evento permite marcarlo como interno
El modal de "nuevo evento"/"editar evento" (vista de coordinación) SHALL incluir un control para
marcar el evento como interno, persistido en `EVENTOS.INTERNO`.

#### Scenario: Coordinador marca un evento como interno
- **WHEN** el usuario crea un evento asociado a un ticket (`COD_RECLAMO` presente) y marca la opción
  de "interno" antes de guardar
- **THEN** el evento se graba con `EVENTOS.INTERNO = 1`

#### Scenario: Coordinador no marca la opción
- **WHEN** el usuario crea un evento sin marcar la opción de "interno"
- **THEN** el evento se graba con `EVENTOS.INTERNO = 0` (comportamiento por defecto)

### Requirement: Un evento interno no notifica al cliente del ticket
Cuando un evento asociado a un ticket se marca como interno, el sistema SHALL omitir el armado del
mensaje al cliente (`MENSAJES_CLIENTES`/`DET_RECLAMOS_CLIENTES`) que hoy se genera siempre que hay
`COD_RECLAMO`.

#### Scenario: Evento de ticket marcado como interno
- **WHEN** se graba un evento con `COD_RECLAMO` no nulo e `INTERNO = 1`
- **THEN** no se inserta ningún registro nuevo en `MENSAJES_CLIENTES` ni en `DET_RECLAMOS_CLIENTES`
  para ese evento

#### Scenario: Evento de ticket no marcado como interno
- **WHEN** se graba un evento con `COD_RECLAMO` no nulo e `INTERNO = 0`
- **THEN** el sistema arma el mensaje al cliente exactamente igual que el comportamiento actual
