# cliente-visible-modal-detalle-evento Specification

## Purpose

Muestra el nombre del cliente del ticket asociado a un evento en el modal de detalle de
`abm/agendaEventoTickets`, para que el operador identifique de un vistazo a qué cliente corresponde
la cita sin tener que abrir el ticket.

## Requirements

### Requirement: Nombre del cliente visible en el modal de detalle de evento

Al abrir el modal de detalle/edición de un evento en `abm/agendaEventoTickets` para un evento ligado
a un ticket (`COD_RECLAMO` no nulo) cuyo cliente está resuelto, `mostrarOrigenEvento()` SHALL mostrar
el nombre/razón social de ese cliente en `#txtClienteTicket`, tanto para eventos traídos por
`PROC_GET_EVTOS_X_USUARIO` como por `PROC_GET_EVTOS_X_CLIENTE` (y `PROC_GET_EVTOS_X_USU_CLIENTE`, si
también se usa para listar eventos del calendario).

#### Scenario: Evento de ticket con cliente resuelto (eventos propios)

- **WHEN** se abre el modal de detalle de un evento devuelto por `PROC_GET_EVTOS_X_USUARIO` cuyo
  ticket asociado tiene un cliente resuelto
- **THEN** `#txtClienteTicket` muestra el nombre/razón social de ese cliente

#### Scenario: Evento de ticket con cliente resuelto (eventos del cliente del ticket actual)

- **WHEN** se abre el modal de detalle de un evento devuelto por `PROC_GET_EVTOS_X_CLIENTE` cuyo
  ticket asociado tiene un cliente resuelto
- **THEN** `#txtClienteTicket` muestra el nombre/razón social de ese cliente

#### Scenario: Evento sin ticket asociado

- **WHEN** se abre el modal de detalle de un evento sin `COD_RECLAMO` (evento libre o de tarea
  interna)
- **THEN** `#txtClienteTicket` queda vacío, igual que hoy, sin error

#### Scenario: Eventos creados antes del fix

- **WHEN** se abre el modal de detalle de un evento ya existente, creado antes de este cambio, cuyo
  ticket asociado tiene un cliente resuelto
- **THEN** `#txtClienteTicket` muestra el nombre del cliente igual que para un evento creado después
  del cambio, ya que el dato de cliente se resuelve en el momento de la consulta (join por
  `COD_RECLAMO`), no se depende de un valor guardado en el evento al crearlo
