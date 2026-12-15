**Tarea JKmate:** #6455 -- Autocompletar descripción de agenda con hito inicial del chat del ticket

## Why

Al agendar un evento desde un ticket en `abm/agendaEventoTickets`, `#txtDescripcion` ya se precarga
con `PEDIDO_NORMALIZADO` (un resumen normalizado del pedido), pero cuando ese campo viene nulo o
vacío el usuario tiene que tipear a mano un resumen del problema, duplicando texto que ya existe en
el primer mensaje del chat del ticket (el que escribe el cliente al crearlo).

## What Changes

- En `abm/agendaEventoTickets`, cuando `PROC_GET_INFO_TICKET_PORTAL` devuelve `PEDIDO_NORMALIZADO`
  nulo o vacío para el `nroTicket` de la URL, completar `descripcionTicket` (y por lo tanto
  `#txtDescripcion` al abrir "Nuevo Evento") con el `TEXTO_HITO` del primer mensaje del chat cuya
  autoría es el cliente (`ES_MENSAJE_CLIENTE = 1`), obtenido de `PROC_GET_HITOS_TICKET_PORTAL`.
- Si `PEDIDO_NORMALIZADO` tiene contenido, no cambia nada: sigue siendo la fuente (sin esta
  consulta adicional).
- Si el ticket no tiene ningún mensaje de cliente en el chat (caso borde), `#txtDescripcion` queda
  vacío, sin error.
- El texto autocompletado sigue siendo editable por el usuario antes de grabar (sin tocar
  `abrirModalNuevoEvento`, que ya lee `descripcionTicket` al abrir el modal).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `agendaEventoTickets/precarga-automatica-segun-origen`: el escenario "Ticket sin pedido
  normalizado" deja de dejar `#txtDescripcion` vacío — ahora cae a buscar el primer mensaje del
  cliente en el chat del ticket antes de dejarlo vacío.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`
  (bloque de resolución de `descripcionTicket` dentro de `iniciarAgendaEventoTickets`, callback de
  `PROC_GET_INFO_TICKET_PORTAL`, líneas ~898-911 de la versión actual).
- **Tools MCP para el cambio estructural**: ninguna — es edición de un evento `.js` ya existente
  (`crear_evento_formulario` no aplica), así que se edita directo el archivo en `eventos/` y después
  se compila con `compilar_y_previsualizar` igual que cualquier cambio de evento.
- **Cambios de BD**: sin cambios de esquema. Se reutiliza `PROC_GET_HITOS_TICKET_PORTAL`, ya
  existente y ya linkeado a este formulario — sin tocar su firma ni su lógica.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — `PROC_GET_HITOS_TICKET_PORTAL`
  ya está linkeado como webservice de `170421176-detalleTicketInterno`; falta confirmar si también
  está linkeado a `170421186-agendaEventoTickets` (ver design.md) antes de usarlo ahí.
