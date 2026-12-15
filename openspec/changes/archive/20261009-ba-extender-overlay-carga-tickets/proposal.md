**Tarea JKmate:** #6258 -- Aplicar overlay de carga (dots/caballo) a dashboardDesarrollo,
detalleTicket, detalleTicketInterno, agendaEventoTickets y dashboardTicketsCliente

## Why

El overlay de carga reutilizable de la Plantilla "Portal de Tickets" (`mostrarSpinnerCarga`/
`ocultarSpinnerCarga`, con loader de puntos para componentes sueltos y loader "caballo" para
grillas) solo cubría `dashboardTicketsInterno`, `dashboardTicketsCliente`, `misTicketsInterno` y
`misTickets` (change `ba-tickets-loading-component-performance`). El resto de los formularios del
Portal de Tickets que disparan webservices on-load (`dashboardDesarrollo`, `detalleTicket`,
`detalleTicketInterno`, `agendaEventoTickets`) seguían sin ningún indicador de carga, dejando esos
componentes en blanco mientras resuelven.

## What Changes

- `dashboardDesarrollo` (`170421184-FORM_ONLOAD.js`): overlay de puntos en los 6 paneles que
  disparan un webservice propio (resumen del día, reconocimiento de la semana, tendencia 7 días,
  tiempo de resolución, salud del backlog, calidad).
- `detalleTicket` (`170421168-FORM_SCRIPTS.js`): overlay de puntos en el chat de mensajes, el
  presupuesto asociado y la información de agenda.
- `detalleTicketInterno` (`170421176-FORM_SCRIPTS.js`): mismo patrón que `detalleTicket` (chat,
  presupuesto, agenda) más overlay "caballo" en la grilla de tareas internas vinculadas.
- `agendaEventoTickets` (`170421186-FORM_SCRIPTS.js`): overlay de puntos en el calendario (carga
  inicial y cada navegación de mes/vista) y overlay "caballo" en la grilla de agendas disponibles.
- `dashboardTicketsCliente`: revisado -- no requiere cambios. Sus 2 componentes activos (stat
  cards, carrusel de novedades) ya tenían el overlay integrado por el change de referencia. El
  único webservice on-load sin overlay (`getDashPresupuestoCliente`) pinta sobre un panel
  ("Presupuestos") que ya fue eliminado del DOM por el change `ba-dashboard-tickets-cliente-accesos-rapidos`
  -- es una llamada huérfana, no un componente visual real pendiente.
- Fuera de alcance, documentado explícitamente: el panel de información del ticket (título,
  estado, prioridad, tipo, asignado) en `detalleTicket`/`detalleTicketInterno`
  (`recargarInfoTicket()`/`PROC_GET_INFO_TICKET_PORTAL`) no recibió overlay -- sus controles
  (título + 3 badges) no comparten ningún contenedor propio en el DOM actual, y agregar uno
  requeriría una modificación estructural (`crear_control`/reestructurar el layout), fuera del
  alcance de esta tarea (solo edición de eventos JS ya existentes).

## Capabilities

### New Capabilities

- `dashboard_desarrollo/overlay-carga-componentes`: cada panel del dashboard de desarrollo
  alimentado por un webservice (resumen del día, reconocimiento de la semana, tendencia 7 días,
  tiempo de resolución, salud del backlog, calidad) usa el overlay compartido mientras carga.
- `detalle_ticket/overlay-carga-componentes`: el chat de mensajes, el presupuesto asociado y la
  información de agenda de `detalleTicket` usan el overlay compartido mientras cargan.
- `detalle_ticket_interno/overlay-carga-componentes`: el chat de mensajes, el presupuesto
  asociado, la información de agenda y la grilla de tareas vinculadas de `detalleTicketInterno`
  usan el overlay compartido (puntos o "caballo" según corresponda) mientras cargan.
- `agendaEventoTickets/overlay-carga-componentes`: el calendario y la grilla de agendas
  disponibles usan el overlay compartido (puntos y "caballo" respectivamente) mientras cargan.

### Modified Capabilities

(ninguna -- `dashboardTicketsCliente/overlay-carga-componentes` no cambia: no se encontró ningún
componente visual activo pendiente de cubrir)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421184-dashboardDesarrollo/eventos/170421184-FORM_ONLOAD.js`.
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`.
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`.
  - `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`.
  - `JK3-ADA/Forms/170421167-dashboardTicketsCliente/`: sin cambios (revisado, nada pendiente).
- **Tools MCP para el cambio estructural**: ninguna -- todo el código se editó directo en
  `eventos/*.js` ya existentes (regla general del repo), seguido de `compilar_y_previsualizar` por
  cada uno de los 4 formularios tocados (los 4 devolvieron `exitoso: true`).
- **Cambios de BD**: sin cambios de esquema (no hay DDL ni INSERT involucrados).
- **Dependencias nuevas**: ninguna -- no se agregó ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json` de ningún formulario.
