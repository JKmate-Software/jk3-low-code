**Tarea JKmate:** #6177 -- Filtrar eventos internos en la vista de cliente de agendaEventoTickets

## Why

En `abm/agendaEventoTickets`, la vista de cliente pinta en el calendario todos los eventos de los
tickets donde el usuario logueado es cliente, sin excluir los marcados como internos
(`EVENTOS.INTERNO = 1`). Un evento interno existe justamente para que el cliente no se entere de él
(por eso no se le notifica vía `MENSAJES_CLIENTES`/`DET_RECLAMOS_CLIENTES`), pero hoy igual lo ve
pintado en su calendario, lo que contradice el propósito del flag.

## What Changes

- Modificar `PROC_GET_EVTOS_X_USU_CLIENTE` para excluir del resultado los eventos con
  `EVENTOS.INTERNO = 1`, dejando pasar solo los que tienen `INTERNO = 0` o `NULL`.
- Sin cambios en la vista de coordinación: sigue mostrando todos los eventos, internos o no.
- Sin cambios en el mecanismo de notificación al cliente (`MENSAJES_CLIENTES`/`DET_RECLAMOS_CLIENTES`).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `agenda_evento_tickets/vista-cliente`: el requirement "Los eventos del cliente se cargan
  automáticamente" pasa a excluir explícitamente los eventos marcados como internos
  (`EVENTOS.INTERNO = 1`).

## Impact

- **Código/formulario afectado**: `abm/agendaEventoTickets` (vista cliente) --
  `JK3-ADA/Forms/-11185-agendaEventoTickets/`. El JS de pintado del calendario no cambia; el filtro
  se resuelve enteramente en el procedure.
- **Tools MCP**: ninguna tool de estructura (no se toca ningún control/columna/evento del
  formulario) -- el único cambio es el script SQL del procedure.
- **Cambios de BD**: sí. Se modifica el `WHERE` de `PROC_GET_EVTOS_X_USU_CLIENTE` (creado en el
  change `flc-agendaeventotickets`, aplicado en
  `db-scripts/agenda_evento_tickets/aplicados/20260924-crear-proc-get-evtos-x-usu-cliente.sql`) para
  agregar la condición `(EV.INTERNO = 0 OR EV.INTERNO IS NULL)`. No cambian parámetros de entrada ni
  columnas de salida.
- **Dependencias nuevas**: ninguna.
- **Consumidores existentes de `PROC_GET_EVTOS_X_USU_CLIENTE`** (verificado con
  `JKMT_DONDE_SE_USA('PROC_GET_EVTOS_X_USU_CLIENTE', NULL, NULL, NULL)`): un único consumidor,
  `abm/agendaEventoTickets` (el propio `FORM_SCRIPTS` del formulario que se está modificando). Riesgo
  **MEDIO** (cambia solo lógica interna del procedure, misma firma de parámetros y campos de
  resultado) -- no hay otros formularios/webservices/browsers/reportes que dependan de este
  procedure.
