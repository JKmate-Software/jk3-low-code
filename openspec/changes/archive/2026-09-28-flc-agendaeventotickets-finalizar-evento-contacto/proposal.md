**Tarea JKmate:** #6185 -- Agregar boton Finalizar evento, color de eventos finalizados y contacto de ticket en modal - agendaEventoTickets

## Why

En `abm/agendaEventoTickets` el operador que arma la agenda no tiene forma de marcar explícitamente
un evento como finalizado ni de distinguirlo visualmente en el calendario, por lo que puede no darse
cuenta de que un lugar/horario ya quedó libre y no reutilizarlo. Además, la modal de detalle del
evento no muestra la persona a contactar del ticket asociado, dato que el operador hoy tiene que ir a
buscar al ticket por separado.

## What Changes

- Nuevo botón "Finalizar evento" en la modal `#modalNuevoEvento` (HTML de `CONTROL_CALENDARIO_MODAL`),
  visible solo en la vista de coordinación (`_es_cliente = false`) y solo para un evento existente no
  finalizado. Al confirmarse, invoca un webservice nuevo que marca `EVENTOS.REALIZADO = 1` para ese
  `COD_EVENTO`.
- Nuevo stored procedure `PROC_FINALIZAR_EVENTO` (marca `REALIZADO = 1` por `COD_EVENTO`, contrato
  `RESULTADO`/`MENSAJE_ERROR`) — deliberadamente no se reutiliza `PROC_MODIFICAR_EVENTO` (ver Impact).
- `PROC_GET_EVTOS_X_USUARIO` (vista de coordinación) agrega `REALIZADO` como columna de salida.
  `pintarEventos()` pinta de fondo verde claro (`#c8e6c9`) los eventos con `REALIZADO = 1`, sin afectar
  el color normal (`evento.COLOR`) de los eventos no finalizados.
- La modal de evento agrega un campo de solo lectura "Contacto" con la persona a contactar del ticket
  asociado (`PROC_GET_INFO_TICKET_PORTAL.CONTACTO`), visible cuando el evento tiene `COD_RECLAMO`.

## Capabilities

### New Capabilities
- `agenda_evento_tickets/finalizar-evento`: botón para marcar un evento como finalizado y el
  indicador visual (color verde claro) del evento finalizado en el calendario de la vista de
  coordinación.

### Modified Capabilities
- `agenda_evento_tickets/ticket-asociado-evento`: la modal de evento, además del ticket y su cliente,
  ahora también muestra la persona a contactar del ticket asociado.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421186-agendaEventoTickets/` — control
  `CONTROL_CALENDARIO_MODAL` (HTMLBOX de la modal: nueva fila "Contacto" + botón "Finalizar evento") y
  evento `FORM_SCRIPTS` (`eventos/170421186-FORM_SCRIPTS.js`: `pintarEventos()`, `abrirModalEditarEvento()`,
  nuevo handler de click del botón).
- **Tools MCP para el cambio estructural**: `modificar_control` sobre `CONTROL_CALENDARIO_MODAL` (nueva
  fila de contacto + botón en el HTML de la modal); edición directa del `.js` de `FORM_SCRIPTS`
  (evento ya existente); `crear_webservice_desde_procedure` para dar de alta el webservice
  `PROC_FINALIZAR_EVENTO` una vez aplicado el script de BD, y `linkear_webservice_formulario` para
  declararlo como dependencia nueva.
- **Cambios de BD**:
  - Nuevo procedure `PROC_FINALIZAR_EVENTO` (alta) — script en
    `db-scripts/agenda_evento_tickets/pendientes/`.
  - `PROC_GET_EVTOS_X_USUARIO` (modificación — agrega columna de salida `REALIZADO`, riesgo BAJO) —
    script en `db-scripts/agenda_evento_tickets/pendientes/`.
  - `PROC_GET_EVTOS_X_USU_CLIENTE` (vista cliente) y `PROC_GET_EVENTO_X_CODIGO` (ya devuelve
    `REALIZADO`) NO se modifican — el indicador visual y el botón son solo de la vista de
    coordinación, fuera de alcance para la vista cliente.
  - Se evalúa reutilizar `PROC_MODIFICAR_EVENTO` (ya existe, actualiza `EVENTOS.REALIZADO` entre otros
    campos) pero se descarta: además de requerir reenviar el registro completo, ese procedure borra
    `EVENTOS_USUARIOS` y los sub-eventos (`COD_EVENTO_PRINCIPAL`) del evento editado — efecto colateral
    fuera del alcance declarado en la tarea ("no se modifica la lógica de liberación/reserva del
    lugar"). `PROC_FINALIZAR_EVENTO` es un SP nuevo, acotado a un solo `UPDATE` del flag.
  - Consumidores existentes de `PROC_GET_EVTOS_X_USUARIO` relevados con `JKMT_DONDE_SE_USA`:
    `abm/agendaEventoTickets` (riesgo BAJO, es este mismo change), `abm/agendaEvento` (riesgo BAJO —
    agrega una columna de salida que ese formulario no usaba y puede seguir ignorando sin romperse),
    `abm/agendaEventoTicketsNOUSAR` (formulario marcado como no usado, riesgo BAJO/nulo).
- **Dependencias nuevas a declarar en `dependencias.json`**: `PROC_FINALIZAR_EVENTO` (nuevo
  webservice).
