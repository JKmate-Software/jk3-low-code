**Tarea JKmate:** #6031 -- Reemplazar bloques Mis tickets/Mis facturas por 4 botones en dashboardticketscliente

## Why

El dashboard `dashboardTicketsCliente` hoy repite, en bloques "Mis tickets"/"Mis facturas" embebidos
(grillas con badges de filtro), algo que ya resuelven mejor los ABMs dedicados `misTickets` y
`misFacturas`, y no ofrece ningún acceso directo a la agenda de eventos del cliente. Además, el
botón suelto "Nuevo ticket" de arriba de la pantalla queda redundante en cuanto existe un acceso
equivalente en la nueva fila de accesos rápidos. El cliente pidió simplificar la pantalla a un set
de accesos directos y, de paso, sumar al panel de estadísticas existente el dato de presupuestos
aprobados.

## What Changes

- Quitar el botón suelto "Nuevo ticket" de la parte superior del formulario (`CONTROL_FORM_1704214`).
- Quitar el panel "Mis tickets" (`CONTROL_FORM_1704244`: grilla `GRID_TICKETS` + badges de filtro) y
  el panel "Facturas recientes"/"Mis facturas" (`CONTROL_FORM_1704243`: grilla `GRID_FACTURAS`),
  ambos dentro del tab "Tickets recientes". Se quita también el tab "Tickets recientes"
  (`CONTROL_FORM_1704215`/`1704218`) y el panel "Presupuestos" (`CONTROL_FORM_17042335`) por
  completo -- pedido en vivo del desarrollador durante la implementación, revierte el Non-Goal
  original de no tocar ese panel (ver design.md - Decisions).
- Agregar en su lugar un nuevo bloque "Qué querés hacer" con 4 accesos directos (adaptación del
  componente de referencia a 4 columnas, sin la card "Manuales de ayuda" que no aplica a este
  alcance):
  - NUEVO TICKET → `/abm/ingreso_reclamo`
  - MIS TICKETS → `/abm/misTickets`
  - MIS FACTURAS → `/abm/misFacturas`
  - MI AGENDA → `/abm/agendaEvento`
- Agregar una quinta card "Presupuestos aprobados" al bloque de estadísticas existente
  (`CONTROL_FORM_1704212`, "ESTADISTICAS"), alimentada por un campo nuevo en el procedimiento/
  webservice que ya llena ese bloque (`PROC_GET_DASH_TICKETS_RESUMEN` / `getDashTicketsResumen`).
- Agregar un ítem "Mi agenda" en el sidebar del Portal de Tickets
  (`JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, función `crearListadoTiposReclamosMenu`),
  visible tanto para admin como para cliente (sin condicional `esAdmin`), apuntando a
  `/abm/agendaEvento`.
- El bloque "Novedades y noticias" (`CONTROL_FORM_1704231`) no se modifica.

## Capabilities

### New Capabilities
- `dashboardTicketsCliente/accesos-rapidos`: reemplazo de los bloques embebidos "Mis tickets"/"Mis
  facturas" y del botón suelto "Nuevo ticket" por una fila de 4 accesos directos (MIS TICKETS, MI
  AGENDA, MIS FACTURAS, NUEVO TICKET) que navegan a sus ABMs correspondientes.
- `dashboardTicketsCliente/estado-cuenta-presupuestos-aprobados`: nueva card "Presupuestos
  aprobados" en el bloque de estadísticas del dashboard, con su dato provisto por el procedimiento/
  webservice que ya alimenta ese bloque.
- `portal_de_tickets/sidebar-mi-agenda`: nuevo ítem "Mi agenda" en el sidebar del Portal de
  Tickets, visible tanto para admin como para cliente, apuntando a `/abm/agendaEvento`.

### Modified Capabilities
(ninguna -- no hay specs existentes sobre `dashboardTicketsCliente` ni sobre el sidebar del Portal
de Tickets todavía)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421167-dashboardTicketsCliente` (controles
  `CONTROL_FORM_1704214`, `CONTROL_FORM_1704212`, `CONTROL_FORM_1704243`, `CONTROL_FORM_1704244`, y
  los eventos `FORM_ONLOAD`/`FORM_SCRIPTS` de ese formulario) + `JK3-ADA/Plantillas/Portal de
  Tickets/plantilla.js` (función `crearListadoTiposReclamosMenu`).
- **Tools MCP**: `eliminar_control` (botón "Nuevo ticket", panel "Mis tickets", panel "Facturas
  recientes"), `modificar_control` (agregar card nueva al HTMLBOX de `ESTADISTICAS`),
  `crear_control` (nuevo bloque de accesos directos), `compilar_y_previsualizar` al final de la
  tanda. Edición directa de eventos ya existentes (`FORM_ONLOAD`/`FORM_SCRIPTS`) para quitar las
  llamadas/funciones que quedan sin control asociado y agregar la lectura del nuevo campo. Edición
  directa de `plantilla.js` (no es formulario, no usa tools MCP de formularios).
- **Cambios de BD**: modificación de `PROC_GET_DASH_TICKETS_RESUMEN` (agrega un campo de salida
  nuevo, no quita/renombra/cambia tipo de ninguno existente) -- se redacta como script en
  `db-scripts/dashboardTicketsCliente/pendientes/` y espera confirmación explícita del
  desarrollador antes de aplicarse. El webservice `getDashTicketsResumen` debe actualizarse para
  reflejar esa nueva columna de salida.
- **Dependencias nuevas**: ninguna -- los 4 destinos (`/abm/ingreso_reclamo`, `/abm/misTickets`,
  `/abm/misFacturas`, `/abm/agendaEvento`) son rutas de formularios existentes, no
  webservices/browsers/reportes a linkear en `dashboardTicketsCliente`.
- **Consumidores de `PROC_GET_DASH_TICKETS_RESUMEN`/`getDashTicketsResumen`** (vía
  `JKMT_DONDE_SE_USA`, los 3 con riesgo BAJO -- el cambio solo agrega un campo de salida nuevo):
  - `abm/dashboardTicketsCliente` (`FORM_ONLOAD`) -- el propio formulario de este change.
  - `abm/dashboardTicketsInterno` (`FORM_ONLOAD`) -- riesgo BAJO, no se modifica su código.
  - `abm/misTicketsInterno` (`FORM_ONLOAD` y `FORM_SCRIPTS`) -- riesgo BAJO, no se modifica su
    código.
- **Código que queda sin uso**: al quitar los paneles "Mis tickets"/"Facturas recientes", las
  funciones `cargarTickets()`, `cargarFacturas()`, `verTicket()` y el listener
  `$(document).on("filtros:changed", ...)` de `FORM_SCRIPTS`/`FORM_ONLOAD` quedan sin control que
  los dispare -- se comentan con fecha y desarrollador (convención del repo: no se borra código),
  no se eliminan directamente.
