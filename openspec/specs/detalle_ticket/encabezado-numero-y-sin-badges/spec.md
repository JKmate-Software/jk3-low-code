# detalle_ticket/encabezado-numero-y-sin-badges Specification

## Purpose

Mostrar el número de ticket formateado directamente en el título de la vista cliente del
detalle de ticket, y quitar los badges redundantes que hoy aparecen debajo del título.

## Requirements

### Requirement: Título con número de ticket formateado
El título del formulario `abm/detalleTicket` (control `titulo-detalle-ticket`) SHALL mostrar el
texto `"#T-<nro_ticket> <asunto>"`, donde `<nro_ticket>` es `codReclamo` y `<asunto>` es
`datos.TITULO_TICKET` devuelto por `PROC_GET_INFO_TICKET_PORTAL`.

#### Scenario: Carga del detalle de ticket en vista cliente
- **WHEN** se ejecuta `cargarInformacionTicket(datos)` al recargar la información del ticket
  (`recargarInfoTicket`) en `abm/detalleTicket`
- **THEN** el control `titulo-detalle-ticket` muestra `"#T-" + codReclamo + " " + datos.TITULO_TICKET`

### Requirement: Sin badges debajo del título
El formulario `abm/detalleTicket` SHALL dejar de mostrar los controles de badge de número, estado y
prioridad (`nro-ticket-badge`, `estado-ticket-badge`, `prioridad-ticket-badge`) que hoy aparecen
debajo del título.

#### Scenario: Apertura del detalle de ticket en vista cliente
- **WHEN** se abre `abm/detalleTicket` para cualquier ticket
- **THEN** no existen en el formulario los controles `nro-ticket-badge`, `estado-ticket-badge` ni
  `prioridad-ticket-badge`
