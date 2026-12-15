**Tarea JKmate:** #6203 -- agendaEventoTickets: pintar de otro color los eventos de tickets en estado finalizado

## Why

En `abm/agendaEventoTickets`, los eventos de calendario que provienen de un ticket (`EVENTOS.COD_RECLAMO`)
ya finalizado se ven exactamente igual que los eventos de tickets todavía activos. El usuario no puede
distinguir de un vistazo qué agendas ya no requieren seguimiento, lo que obliga a abrir cada ticket para
confirmar su estado.

## What Changes

- Los eventos del calendario de `abm/agendaEventoTickets` cuyo ticket asociado (`COD_RECLAMO`) está en
  estado finalizado se pintan con un color distinto al resto de los eventos.
- Los eventos sin ticket asociado, o cuyo ticket no está finalizado, conservan el color/comportamiento
  actual (sin cambios).

## Capabilities

### New Capabilities
- `agendaEventoTickets/color-evento-ticket-finalizado`: color diferenciado para eventos de calendario
  cuyo ticket vinculado está finalizado.

### Modified Capabilities
(ninguna — no se identificó ningún spec ya archivado para `agendaEventoTickets`)

## Impact

- **Formulario:** `abm/agendaEventoTickets` (`COD_PROCESO_SISTEMA = -11185`), montado en modo
  inspección en `JK3-ADA/Inspect/-11185-agendaEventoTickets/` (esa proyección de solo lectura no trae
  `AGENTS.md`/`dependencias/dependencias.json` — son artefactos de un checkout de desarrollo real, que
  se tomará recién en la sección 3 de `tasks.md` al implementar el JS).
- **Control:** `CONTROL_CALENDARIO_MODAL` (`COD_PROCESO_SISTEMA_CONTROL = 170422551`, tipo 29, HTML
  embebido con FullCalendar). El pintado ocurre en `pintarEventos()` dentro del evento de formulario
  `FORM_SCRIPTS`, no en un evento propio del control.
- **Datos:** `EVENTOS.COD_RECLAMO` vincula el evento con el ticket. El estado del ticket no vive en
  `RECLAMOS` sino en la cadena `RECLAMOS → DET_RECLAMOS_CLIENTES.COD_RESULTADO_RECLAMO →
  RESULTADOS_RECLAMOS.COD_ESTADO_RECLAMO → ESTADOS_RECLAMOS.FINALIZADO` (mismo join que ya usa el
  procedure existente `PROC_GET_ESTADO_RECLAMO_FINALIZ`). Los dos SP que alimentan el calendario
  (`PROC_GET_EVTOS_X_USUARIO` para el modo agente interno, `PROC_GET_EVTOS_X_USU_CLIENTE` para el modo
  portal cliente) no devuelven hoy `COD_RECLAMO` ni nada del estado — Rama B confirmada (ver
  design.md): a ambos hay que agregarles un campo de salida `TICKET_FINALIZADO`.
  **Consumidores relevados con `JKMT_DONDE_SE_USA`:**
  - `PROC_GET_EVTOS_X_USUARIO`: usado por `abm/agendaEventoTickets` (este formulario, `FORM_SCRIPTS`)
    y también por `abm/agendaEvento` (`FORM_SCRIPTS`) — un formulario de agenda sin ticket asociado.
    Riesgo **BAJO**: agregar una columna de salida nueva no rompe consumidores que solo leen las
    columnas existentes por nombre; `abm/agendaEvento` no necesita ni usa el flag nuevo, pero no se ve
    afectado por su presencia.
  - `PROC_GET_EVTOS_X_USU_CLIENTE`: único consumidor es `abm/agendaEventoTickets`. Riesgo **BAJO**.
- **Tools MCP:** el color se resuelve en el cliente (`pintarEventos`, vía
  `crear_evento_formulario`/edición directa del `.js` de `FORM_SCRIPTS` ya existente) una vez que
  ambos SP expongan `TICKET_FINALIZADO` — el cambio estructural sobre el formulario es nulo o mínimo.
  El cambio de BD (alterar los dos SP) va a `db-scripts/agendaEventoTickets/pendientes/` (ver
  `db-scripts/README.md`), nunca ejecutado directo.
- **Dependencias:** `PROC_GET_EVTOS_X_USUARIO` y `PROC_GET_EVTOS_X_USU_CLIENTE` ya están linkeados como
  webservices del formulario (`listar_webservices_del_formulario`) — no hace falta linkear nada nuevo.
- **Tests:** el formulario tiene un historial de tests E2E (Playwright) inestables ajenos a este cambio,
  según indicó quien cargó la tarea (FLEHMANN) — no forzar que pasen si fallan por motivos no
  relacionados.
