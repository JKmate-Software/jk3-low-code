**Tarea JKmate:** #6178 -- Mostrar ticket asociado en agendaEventoTickets (grilla, modal y boton de detalle)

## Why

En `abm/agendaEventoTickets`, cuando un evento viene de un ticket (`EVENTOS.COD_RECLAMO` no nulo) esa
información no se ve en ningún lado de la UI: ni en la grilla/calendario, ni en la modal del evento.
Coordinar sin ver a qué ticket corresponde cada evento obliga a ir a buscarlo aparte en otra pantalla.

## What Changes

- En el calendario/grilla, anteponer el número de ticket (`COD_RECLAMO`) al título de cada evento que
  tenga un ticket asociado. Eventos sin ticket se muestran igual que hoy.
- En la modal de alta/edición/vista del evento, agregar 2 campos de solo lectura: número de ticket y
  cliente del ticket (resuelto vía `RECLAMOS` -> cliente). Visibles tanto en vista coordinación como
  en vista cliente, solo cuando el evento tiene `COD_RECLAMO`.
- En esa misma modal, agregar un botón "Ver ticket" que abra el detalle del reclamo, reutilizando la
  navegación ya existente en el ERP hacia un reclamo — visible únicamente en la vista de coordinación
  (`USUARIOS.DE_CREAR = 1`). No se agrega para la vista cliente en este change.
- Puede requerir modificar el/los stored procedure(s) que alimentan hoy el calendario para que
  también devuelvan `COD_RECLAMO` y el cliente del ticket.

## Capabilities

### New Capabilities
- `agenda_evento_tickets/ticket-asociado-evento`: muestra el ticket asociado a un evento (número y
  cliente) en el calendario y en la modal de evento, con botón de detalle solo en la vista de
  coordinación.

### Modified Capabilities
(sin cambios de requirements en `vista-coordinacion`/`vista-cliente`/`evento-interno`/
`asistentes-multiples` — esas capabilities siguen intactas; esta es una capability nueva y
transversal a ambas vistas.)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170421186-agendaEventoTickets` (`abm/agendaEventoTickets`).
- **Tools MCP para el cambio estructural**: `modificar_control`/`crear_control` sobre la modal de
  evento (2 campos de solo lectura + botón "Ver ticket"), `crear_evento_control`/edición de JS
  existente en `eventos/` para pintar el prefijo de ticket en el calendario y para el `onClick` del
  botón, y `compilar_y_previsualizar` al final del lote.
- **Cambios de BD**: sí — los 2 SPs que hoy alimentan el calendario no traen `COD_RECLAMO` ni datos
  de cliente del reclamo como salida:
  - `PROC_GET_EVTOS_X_USU_CLIENTE` (vista cliente, confirmado con `JKMT_DONDE_SE_USA`: solo lo usa
    `abm/agendaEventoTickets` — riesgo BAJO al agregar columnas de salida).
  - `PROC_GET_EVTOS_X_USUARIO` (vista coordinación, confirmado con `JKMT_DONDE_SE_USA`: también lo
    usa `abm/agendaEvento` además de `abm/agendaEventoTickets` — riesgo BAJO si el cambio es
    exclusivamente agregar columnas de salida nuevas sin tocar las existentes ni los parámetros, ya
    que `abm/agendaEvento` simplemente ignorará las columnas nuevas).

  El script correspondiente se escribe en `db-scripts/agenda_evento_tickets/pendientes/<nombre>.sql`
  y espera confirmación explícita del desarrollador antes de aplicarse (regla dura de este repo, ver
  `CLAUDE.md`).
- **Dependencias nuevas**: si el botón "Ver ticket" navega llamando a un webservice/browser que hoy
  no está linkeado a este formulario en `dependencias/dependencias.json`, se detecta y linkea recién
  con confirmación explícita del desarrollador (no de forma automática).
