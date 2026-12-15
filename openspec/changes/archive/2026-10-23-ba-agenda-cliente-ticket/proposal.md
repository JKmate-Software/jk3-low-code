**Tarea JKmate:** #6450 -- Pintar agenda del cliente del ticket en pantalla de agendar (agendaEventoTickets)

## Why

En `abm/agendaEventoTickets`, al agendar un evento desde un ticket solo se pintan los eventos del
usuario responsable seleccionado. El cliente puede terminar con dos citas superpuestas en el mismo
horario si distintos operadores lo agendan por separado, porque nadie ve la agenda del cliente en el
momento de elegir el horario.

## What Changes

- Al abrir `abm/agendaEventoTickets` desde un ticket, además de los eventos del responsable
  (comportamiento actual, sin cambios), se cargan y pintan en el mismo calendario los eventos
  existentes del cliente del ticket (`EVENTOS.COD_CLIENTE`), en un color distinto al de la agenda del
  responsable.
- Nuevo procedure `PROC_GET_EVTOS_X_CLIENTE` (mismo patrón que `PROC_GET_EVTOS_X_USUARIO`, filtrando
  por `EVENTOS.COD_CLIENTE` en vez de `COD_USUARIO_CREADOR`) y su webservice asociado.
- El formulario guarda el `COD_CLIENTE` del ticket (ya disponible como `COD_CLIENTE_TICKET` en la
  respuesta de `PROC_GET_INFO_TICKET_PORTAL`, hoy no persistido en ninguna variable) para poder
  usarlo al pedir los eventos del cliente.

## Capabilities

### New Capabilities
- `agendaEventoTickets/pintar-eventos-cliente-ticket`: pintado en el calendario de los eventos del
  cliente del ticket que se está agendando, en paralelo a los del responsable.

### Modified Capabilities
(ninguna -- no cambia el contrato de requisitos ya documentado para los eventos del responsable; solo
se agrega una fuente de eventos nueva)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`
  (función `obtenerEventos`, rama `else` del operador; y el handler de `PROC_GET_INFO_TICKET_PORTAL`
  en la misma IIFE que hoy no guarda `COD_CLIENTE_TICKET`).
- **Tools MCP**: no hay cambios de controles/columnas de grilla. Se usa `linkear_webservice_formulario`
  para declarar el webservice nuevo una vez creado, y edición directa del `.js` ya existente (evento de
  formulario ya existente, no requiere `crear_evento_formulario`).
- **Cambios de BD**: nuevo procedure `PROC_GET_EVTOS_X_CLIENTE` -- el script queda en
  `db-scripts/agendaEventoTickets/pendientes/` esperando confirmación del desarrollador antes de
  ejecutarse (ver tasks.md).
- **Dependencias nuevas**: el webservice nuevo sobre `PROC_GET_EVTOS_X_CLIENTE` debe agregarse a
  `JK3-ADA/Forms/170421186-agendaEventoTickets/dependencias/dependencias.json` una vez creado y
  linkeado.
