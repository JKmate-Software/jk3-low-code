# detalle_ticket_interno/encabezado-numero-empresa-y-sin-badges Specification

## Purpose

Mostrar el número de ticket formateado en el título de la vista interna del detalle de ticket,
agregar debajo una línea con la empresa/cliente del ticket (dato solo relevante en la vista
interna), y quitar los badges redundantes que hoy aparecen debajo del título.

## Requirements

### Requirement: Título con número de ticket formateado
El título del formulario `abm/detalleTicketInterno` (control `titulo-detalle-ticket`) SHALL mostrar
el texto `"#T-<nro_ticket> <asunto>"`, donde `<nro_ticket>` es `codReclamo` y `<asunto>` es
`datos.TITULO_TICKET` devuelto por `PROC_GET_INFO_TICKET_PORTAL`.

#### Scenario: Carga del detalle de ticket en vista interna
- **WHEN** se ejecuta `cargarInformacionTicket(datos)` al recargar la información del ticket
  (`recargarInfoTicket`) en `abm/detalleTicketInterno`
- **THEN** el control `titulo-detalle-ticket` muestra `"#T-" + codReclamo + " " + datos.TITULO_TICKET`

### Requirement: Línea de empresa/cliente debajo del título
El formulario `abm/detalleTicketInterno` SHALL mostrar, debajo del título, una línea de descripción
con el nombre de la empresa/cliente del ticket, obtenido del nuevo campo de salida de
`PROC_GET_INFO_TICKET_PORTAL` que expone el nombre (`CLIENTES.NOMBRE` vía `COD_CLIENTE`).

#### Scenario: Carga del detalle de ticket en vista interna
- **WHEN** se ejecuta `cargarInformacionTicket(datos)` en `abm/detalleTicketInterno` y
  `PROC_GET_INFO_TICKET_PORTAL` devuelve el nombre de la empresa/cliente
- **THEN** debajo del control `titulo-detalle-ticket` se muestra ese nombre en una línea de
  descripción, con el mismo estilo usado para esa línea en otros ABMs del sistema

### Requirement: Sin línea de empresa en la vista cliente
El formulario `abm/detalleTicket` (vista cliente) SHALL NOT mostrar la línea de descripción de
empresa/cliente, ya que en esa vista el cliente es la propia empresa.

#### Scenario: Apertura del detalle de ticket en vista cliente
- **WHEN** se abre `abm/detalleTicket` para cualquier ticket
- **THEN** no aparece ninguna línea de descripción con el nombre de la empresa/cliente debajo del
  título

### Requirement: Sin badges debajo del título
El formulario `abm/detalleTicketInterno` SHALL dejar de mostrar los controles de badge de número,
estado y prioridad (`nro-ticket-badge`, `estado-ticket-badge`, `prioridad-ticket-badge`) que hoy
aparecen debajo del título.

#### Scenario: Apertura del detalle de ticket en vista interna
- **WHEN** se abre `abm/detalleTicketInterno` para cualquier ticket
- **THEN** no existen en el formulario los controles `nro-ticket-badge`, `estado-ticket-badge` ni
  `prioridad-ticket-badge`
