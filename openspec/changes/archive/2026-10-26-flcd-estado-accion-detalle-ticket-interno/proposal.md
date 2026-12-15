**Tarea JKmate:** #6474 -- Agregar renglon "Estado - Accion" en panel Informacion de detalleTicketInterno

## Why

En el panel "Información" de `abm/detalleTicketInterno` hoy se muestra solo el estado del ticket
(`ESTADOS_RECLAMOS.ESTADO`), sin la acción/resultado concreto que lo acompaña
(`RESULTADOS_RECLAMOS.DESCRIPCION`). Para entender de un vistazo qué pasó con un ticket hace falta
abrir el modal de edición o revisar el historial. Mostrar ambos valores juntos en esa misma fila da
ese contexto sin un clic adicional.

## What Changes

- El renglón "Estado" existente del panel "Información" pasa a mostrar también la acción/resultado
  vigente del ticket, con el label "Estado - Accion ->", sin agregar ningún renglón nuevo a la card.
- `PROC_GET_INFO_TICKET_PORTAL` agrega una columna de salida nueva, `RESULTADO VARCHAR(100)`
  (`RESULTADOS_RECLAMOS.DESCRIPCION`), reusando el join que ya tiene con `RESULTADOS_RECLAMOS` —
  mismo patrón que ya usa `PROC_GET_TICKETS_ADMIN_PORTAL` de `abm/misTicketsInterno`. Cambio
  puramente aditivo: ninguna columna existente cambia.

## Capabilities

### New Capabilities
- `detalle_ticket_interno/estado-accion-panel-informacion`: el panel "Información" muestra, en el
  renglón de estado, el par estado + acción/resultado vigente del ticket.

### Modified Capabilities
(ninguna — no se modifica el requirement de `preseleccion-resultado-edicion-ticket`, que sigue
dependiendo del mismo `COD_ESTADO` sin cambios)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421176-detalleTicketInterno/` — control HTMLBOX
  `CONTROL_FORM_1704235` (COD_PROCESO_SISTEMA_CONTROL 17042156, "panel info") y
  `eventos/170421176-FORM_SCRIPTS.js` (función que puebla `#estado-ticket`, ~línea 135).
- **Tools MCP**: `modificar_control` sobre `CONTROL_FORM_1704235` para el HTML de la fila; edición
  directa del `.js` existente para el seteo del nuevo valor (no se crea un evento nuevo).
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_GET_INFO_TICKET_PORTAL` — agrega la columna de
  salida `RESULTADO`. Ver `db-scripts/detalleTicketInterno/pendientes/` (script) y
  `db-scripts/detalleTicketInterno/rollback/` (estado previo).
- **Dependencias nuevas**: ninguna (el webservice `PROC_GET_INFO_TICKET_PORTAL` ya está linkeado).
- **Consumidores existentes de `PROC_GET_INFO_TICKET_PORTAL`** (vía `JKMT_DONDE_SE_USA`):
  `abm/agendaEvento`, `abm/agendaEventoTickets`, `abm/agendaEventoTicketsErr`, `abm/detalleTicket`,
  `abm/emisioncomprobantev2`, `abm/pruebaAdjuntos` — riesgo **BAJO** en todos (agregar columna de
  salida no rompe a ningún consumidor existente); no se modifican.
