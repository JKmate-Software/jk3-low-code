**Tarea JKmate:** #7042 — Reordenar datos mostrados en eventos de agenda al agendar desde un ticket (abm&agendaEventosTicket)

## Why

Al agendar un evento desde dentro de un ticket (`abm/detalleTicketInterno` embebiendo
`abm/agendaEventoTickets`), el bloque de "responsable" de cada evento oculta hoy el nombre del
cliente (evento propio) o solo muestra el nombre de usuario sin el cliente (evento "ambar", de otra
agenda). Esto dificulta identificar rápidamente a qué cliente corresponde cada evento visualizado
en ese contexto.

## What Changes

- En contexto de ticket (`_codClienteTicket` seteado), evento propio (`marcadoComoCliente` false):
  el bloque de responsable deja de quedar vacío/oculto y pasa a mostrar el nombre del cliente
  (`extendedProps.clienteReclamo`) antes de la descripción del evento.
- En contexto de ticket, evento de otra agenda del cliente (`marcadoComoCliente` true): se agrega
  el nombre del cliente (`extendedProps.clienteReclamo`) en su propia línea, antes del nombre de la
  agenda/usuario (`extendedProps.responsableTexto`) que ya se muestra hoy.
- Sin contexto de ticket ("mi agenda") no cambia nada.

## Capabilities

### Modified Capabilities

- `agendaEventoTickets/jerarquia-visual-contenido-evento`: cambia el contenido del bloque de
  responsable en contexto de ticket (`Requirement: Contenido del bloque de responsable según
  contexto`) para incluir el nombre del cliente tanto en evento propio como en evento "ambar"; y
  ajusta la estructura de bloques del evento (`Requirement: Distribución del contenido del evento
  en el calendario`) para contemplar la nueva línea de cliente en contexto de ticket.

## Impact

- Código/formulario afectado: `abm/agendaEventoTickets` (ruta a confirmar/tomar por el
  desarrollador dentro de `JK3-ADA/Forms` — no está montado en esta instancia de checkout),
  específicamente `eventos/170421186-FORM_SCRIPTS.js`, función `pintarContenidoEvento()` (y
  posiblemente `mapearEventos()` si hace falta exponer datos adicionales — a confirmar durante el
  apply, ya que `clienteReclamo` según la spec vigente ya se expone en `extendedProps`).
- Tools MCP: no se crean/modifican controles ni columnas de grilla — el cambio es sobre JS de un
  evento ya existente (`modificar` directo del `.js`, no `crear_evento_*`), seguido de
  `compilar_y_previsualizar` según el protocolo del repo.
- Cambios de BD: sin cambios de esquema — `clienteReclamo`/`responsableTexto` ya se resuelven en
  `PROC_GET_EVT_X_USU_TICKETS`/`PROC_GET_EVTOS_X_CLIENTE` según la spec vigente.
- Dependencias: sin dependencias nuevas a declarar en `dependencias/dependencias.json`.
