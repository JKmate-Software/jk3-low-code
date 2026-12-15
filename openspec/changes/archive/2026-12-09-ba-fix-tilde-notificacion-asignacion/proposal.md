**Tarea JKmate:** #7156 -- Bug: falta tilde en "te asigno" (PROC_INS_MEN_TICKET_PORTAL) rompe el parser de campana para "Ticket asignado" (TIPO_NOTIF 5)

## Why

`PROC_INS_MEN_TICKET_PORTAL` arma el texto de la notificación "Ticket asignado" sin tilde (" te
asigno el ticket #"), pero `notifParsearAsignacionAgendamientoCampana()` en
`JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` exige "te asignó" (con tilde) desde la tarea
#7135. El requirement "Texto personalizado con el nombre de quien asigna" de la capability
`detalle_ticket_interno/notificacion-ticket-asignado-desarrollador` ya documenta el formato correcto
con tilde ("<nombre/alias> te asignó el ticket #<COD_RECLAMO>") -- el procedure simplemente no lo
cumple. Mientras el texto quede sin tilde, la fila de la campana y el toast BSNotify de "Ticket
asignado" caen al fallback sin negrita ni link azul clickeable, a diferencia de "Evento de ticket
agendado" que ya arma el texto con tilde y funciona bien.

## What Changes

- Agregar la tilde a `PROC_INS_MEN_TICKET_PORTAL`: cambiar " te asigno el ticket #" (sin tilde) por
  " te asignó el ticket #" (con tilde) en sus dos ramas (`P_ES_COTIZACION_INTERNA = 0` y `= 1`).
- No se toca `PROC_GRABAR_EVT_TICKETS` ni el regex de `plantilla.js` -- ya están bien.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

(ninguna -- el requirement "Texto personalizado con el nombre de quien asigna" de
`detalle_ticket_interno/notificacion-ticket-asignado-desarrollador` ya documenta el formato correcto
con tilde; este change corrige la implementación para que cumpla el spec existente, sin cambiar
ningún comportamiento especificado. `skip_specs: true` en `.openspec.yaml`.)

## Impact

- **Código/formulario afectado**: `PROC_INS_MEN_TICKET_PORTAL` (stored procedure Firebird), usado
  desde `abm/detalleTicketInterno` (modal "Editar información" y "Enviar cotización interna").
- **Tools MCP**: ninguna -- no hay cambio estructural de formulario/control, solo texto dentro del
  cuerpo del SP.
- **Cambios de BD**: sí -- `ALTER PROCEDURE PROC_INS_MEN_TICKET_PORTAL` para agregar la tilde en sus
  dos ramas. Script a escribir en
  `db-scripts/detalleTicketInterno/pendientes/<nombre>.sql` (ver tasks.md), ejecución condicionada a
  confirmación explícita del desarrollador.
- **Dependencias nuevas**: ninguna.
