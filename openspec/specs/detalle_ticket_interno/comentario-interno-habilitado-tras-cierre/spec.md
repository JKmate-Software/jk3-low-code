# detalle_ticket_interno / comentario-interno-habilitado-tras-cierre Specification

## Purpose

Define que los comentarios internos de `abm/detalleTicketInterno` sigan disponibles para el equipo
de soporte aun después de que un ticket se cierre, a diferencia del chat con el cliente.

## Requirements

### Requirement: Comentarios internos habilitados en ticket Finalizado o Cancelado
Cuando `datos.ESTADO` sea `FINALIZADO` o `CANCELADO` (bloque `estadosFinales` del callback de
`PROC_GET_INFO_TICKET_PORTAL` en `170421176-FORM_SCRIPTS.js`), los controles
`#textarea-comentario-interno` y `#BUTTON_ENVIAR_INTERNO` SHALL permanecer habilitados —
únicamente `#textarea-comentario`, `#BUTTON_ENVIAR`, `#BUTTON_ADJ_ARCHIVOS` y
`#BUTTON_ADJ_ARCHIVOS_INTERNO` se deshabilitan vía `deshabilitarBotonPermanente(...)` en ese caso.

#### Scenario: Ticket pasa a Finalizado
- **WHEN** `PROC_GET_INFO_TICKET_PORTAL` devuelve `ESTADO = "FINALIZADO"` para el ticket abierto en
  `abm/detalleTicketInterno`
- **THEN** `#textarea-comentario-interno` y `#BUTTON_ENVIAR_INTERNO` quedan habilitados y el usuario
  puede seguir agregando comentarios internos

#### Scenario: Ticket pasa a Cancelado
- **WHEN** `PROC_GET_INFO_TICKET_PORTAL` devuelve `ESTADO = "CANCELADO"` para el ticket abierto en
  `abm/detalleTicketInterno`
- **THEN** `#textarea-comentario-interno` y `#BUTTON_ENVIAR_INTERNO` quedan habilitados y el usuario
  puede seguir agregando comentarios internos

#### Scenario: El chat con el cliente sigue deshabilitado tras el cierre
- **WHEN** `PROC_GET_INFO_TICKET_PORTAL` devuelve `ESTADO = "FINALIZADO"` o `"CANCELADO"`
- **THEN** `#textarea-comentario` y `#BUTTON_ENVIAR` (chat visible para el cliente) permanecen
  deshabilitados, sin cambios respecto del comportamiento actual
