## Context

`dashboardTicketsCliente` (`JK3-ADA/Forms/170421167-dashboardTicketsCliente`) hoy arma, dentro del
tab "Tickets recientes" (`CONTROL_FORM_1704218`), tres paneles lado a lado: "Mis tickets"
(`CONTROL_FORM_1704244`, grilla `GRID_TICKETS` + badges de filtro, alimentada por
`PROC_GET_TICKETS_CLIENTE_PORTAL` vía `cargarTickets()`), "Facturas recientes"
(`CONTROL_FORM_1704243`, grilla `GRID_FACTURAS`, alimentada por `PROC_GET_FACT_CLIENTE_PORTAL` vía
`cargarFacturas()`) y "Presupuestos" (`CONTROL_FORM_17042335`, badges `badge-pendientes-presupuesto`/
`badge-aprobados` alimentados por `getDashPresupuestoCliente`/`PROC_GET_DASH_PRESU_CLIENTE`). El
bloque de estadísticas superior (`CONTROL_FORM_1704212`, "ESTADISTICAS") se llena en `FORM_ONLOAD`
con `getDashTicketsResumen`/`PROC_GET_DASH_TICKETS_RESUMEN` vía `cargarEstadisticasDashboard()`
(`FORM_SCRIPTS`). El sidebar del Portal de Tickets se genera dinámicamente en
`JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, función `crearListadoTiposReclamosMenu()`
(ver también el change en curso `ba-sidebar-dashboards-portal-tickets`, que ya agregó ahí la sección
"Dashboards" solo-admin). Ver `proposal.md` - Why para la motivación del cambio.

## Goals / Non-Goals

**Goals:**
- Reemplazar los paneles "Mis tickets"/"Facturas recientes" por un bloque puramente de navegación
  (links estáticos), sin agregar ninguna llamada a webservice nueva para ese bloque.
- Sumar el dato de "presupuestos aprobados" al bloque de estadísticas con un cambio aditivo (nuevo
  campo de salida) sobre el procedimiento que ya lo alimenta, sin tocar los campos existentes ni el
  comportamiento de sus otros consumidores (`dashboardTicketsInterno`, `misTicketsInterno`).
- Exponer "Mi agenda" (`/abm/agendaEvento`, ya existente) desde el sidebar del Portal de Tickets
  para ambos roles.

**Non-Goals:**
- No se toca el bloque "Novedades y noticias" (`CONTROL_FORM_1704231`).
- ~~No se toca el panel "Presupuestos" (`CONTROL_FORM_17042335`)~~ -- revertido en vivo durante la
  implementación: el desarrollador pidió eliminar el panel por completo. Ver Decisions más abajo.
- No se construye ningún ABM de agenda -- `/abm/agendaEvento` ya existe, solo se linkea.
- No se renombra el webservice `getDashTicketsResumen` pese a no seguir la convención de naming
  vigente (nombre = nombre del SP) -- es nomenclatura legacy ya en producción con 3 consumidores,
  fuera de alcance de este change.
- No se quitan `PROC_GET_TICKETS_CLIENTE_PORTAL`/`PROC_GET_FACT_CLIENTE_PORTAL` de
  `dependencias/dependencias.json` -- quedan declaradas aunque el JS que las invocaba se comente.

## Decisions

- **Bloque de accesos rápidos como control nuevo, no reutilización de los paneles existentes**: se
  eliminan `CONTROL_FORM_1704244` y `CONTROL_FORM_1704243` (`eliminar_control`) y se crea un control
  HTML nuevo (mismo `COD_TIPO_CONTROL` que `ESTADISTICAS`/`Novedades`). El HTML adapta el Componente 2
  de referencia del cliente: sin la card "Manuales de ayuda" y con los 4 `href="#"` reemplazados por
  las rutas reales (`/abm/ingreso_reclamo`, `/abm/misTickets`, `/abm/misFacturas`,
  `/abm/agendaEvento`). El `<style>` embebido del componente de referencia se incluye tal cual dentro
  del mismo control, igual que ya hacen `ESTADISTICAS` y "Novedades" (HTML + estilos en la propiedad
  `TEXTO`, sin CSS global nuevo) -- se probó moverlo a `plantilla.css` (acotado a `.action-card` para
  no pisar otros íconos `icon-*` de la página) pero el desarrollador confirmó que no tomaba efecto en
  el navegador, así que se revirtió a embebido.
  **Cambios de layout pedidos por el desarrollador durante la implementación (no estaban en la
  propuesta original):**
  - Se quita el `TABCONTAINER`/`TABPANEL` "Tickets recientes" (`CONTROL_FORM_1704215`/`1704218`) por
    completo -- "Qué querés hacer" y "Presupuestos" quedan como controles sueltos a nivel raíz del
    formulario, no dentro de un tab.
  - `RESPONSIVE` final: `col-12 col-xl-7 pe-xl-2` para "Qué querés hacer" y `col-12 col-xl-5
    ps-xl-0` para `CONTROL_FORM_17042335` ("Presupuestos"), para que queden a la misma altura, lado a
    lado, desde `xl` hacia arriba (antes ambos eran `col-12` completo, uno debajo del otro).
  - Orden final de los bloques a nivel raíz del formulario: Estadísticas (`1704212`) → Novedades
    (`1704231`) → Qué querés hacer (`170422533`) → Presupuestos (`17042335`).
  - Grid de las 4 cards: `row-cols-1 row-cols-sm-2 row-cols-xxl-4` (no `row-cols-xl-4` ni el paso
    intermedio `row-cols-md-3` de la versión original) -- se prioriza que las 4 cards se vean siempre
    completas: 1 por fila en mobile, 2x2 en la mayoría de anchos intermedios (sin el estado asimétrico
    3+1), y las 4 en una sola fila en pantallas anchas.
  - **Eliminación completa del panel "Presupuestos" (`CONTROL_FORM_17042335`)**: pedido explícito del
    desarrollador tras ver el resultado real -- contradice el Non-Goal original de la propuesta ("no
    se toca el panel Presupuestos"). Al quedar sola, la card de accesos rápidos vuelve a `RESPONSIVE:
    col-12` (ancho completo, ya no comparte fila con nada). Ver spec.md,
    `dashboardTicketsCliente/accesos-rapidos`, Requirement "Remoción del panel Presupuestos".
  - Se separó el texto "Qué querés hacer" del HTMLBOX de las cards a un control HTMLBOX propio
    (`col-12`, un párrafo `<p class="text-secondary ml-1">...</p>`), replicando el mismo patrón
    título+descripción que ya usa `abm/misTickets` (`CONTROL_FORM_1704286`). Con el mismo patrón se
    agregó una descripción para el título de la página ("Bienvenido a JKmate Portal"): "Gestioná tus
    tickets, presupuestos y facturas desde un mismo lugar." -- tampoco estaba en la propuesta
    original.
- **Nueva card de estadísticas por edición del control existente**: la card "Presupuestos
  aprobados" se agrega directamente al `TEXTO` de `CONTROL_FORM_1704212` vía `modificar_control` (no
  se crea un control nuevo), reusando la misma estructura de card ya presente ahí
  (`card stat-card shadow-sm rounded-3 h-100` + `--card-accent`), con un id nuevo
  `stat_presupuestos_aprobados` (mismo estilo `stat_*` que los ids ya usados en ese bloque).
- **Nombre y origen del campo nuevo del procedimiento**: `PROC_GET_DASH_TICKETS_RESUMEN` suma un
  campo de salida `PRESUPUESTOS_APROBADOS_MES` (27 caracteres, dentro del límite de 31 de Firebird
  3) -- mantiene el estilo de nombres ya usado en ese SP (`TICKETS_ABIERTOS`,
  `TICKETS_CERRADOS_ANIO`, `PRESUPUESTOS_PENDIENTES`). La lógica de conteo se replica de
  `PROC_GET_DASH_PRESU_CLIENTE.PRESU_APROBADOS_MES` (presupuestos con `RC.APROBADO = 1` y
  `FECHA_HORA_APROBO` del mes/año actual) para no inventar un criterio de negocio nuevo.
  **Alternativa considerada y descartada**: hacer que `PROC_GET_DASH_TICKETS_RESUMEN` invoque
  internamente a `PROC_GET_DASH_PRESU_CLIENTE` para no duplicar la subconsulta -- se descarta porque
  el patrón público→público no es el documentado en las convenciones (el patrón es público→privado)
  y porque introduciría una dependencia entre dos SPs públicos con consumidores propios distintos,
  por un ahorro de unas pocas líneas de SQL. Se prefiere la subconsulta autocontenida en cada SP.
- **Ruta del script de BD**: al ser un `CREATE OR ALTER PROCEDURE` sobre un objeto con 3
  consumidores (ver `proposal.md` - Impact), el script va en
  `db-scripts/dashboardTicketsCliente/pendientes/` (el formulario donde se origina y usa este
  change), esperando confirmación explícita del desarrollador antes de aplicarse. Tras aplicarse, el
  webservice `getDashTicketsResumen` debe actualizarse para reconocer la columna de salida nueva --
  paso de la fase de aplicación, no de esta propuesta.
- **Ítem de sidebar sin condicional de rol**: "Mi agenda" se agrega dentro del mismo
  `<li class="nav-item sidebar-item">` que ya contiene "Panel principal"/"Nuevo ticket"/"Mis
  tickets" (líneas 178-180 de `plantilla.js`, sin envolver en `esAdmin`/`!esAdmin`), porque el pedido
  es que lo vea tanto admin como cliente -- mismo criterio que esos tres items, que tampoco llevan
  condicional. Se ubica después de "Mis tickets", antes de los bloques condicionales de "Mis
  Tareas"/"Mis facturas".
- **Limpieza de JS en `dashboardTicketsCliente`**: `cargarTickets()`, `cargarFacturas()`,
  `verTicket()` y el listener `$(document).on("filtros:changed", ...)` (`FORM_SCRIPTS`) quedan sin
  ningún control que los dispare -- se comentan con fecha y desarrollador (convención del repo: no
  se borra código), y se quitan sus llamadas (`cargarTickets();`, `cargarFacturas();`) de
  `FORM_ONLOAD`.

## Risks / Trade-offs

- [Duplicar la subconsulta de "aprobados este mes" en `PROC_GET_DASH_TICKETS_RESUMEN` y en
  `PROC_GET_DASH_PRESU_CLIENTE` en vez de unificarlas] → Riesgo de que ambas definiciones diverjan
  si en el futuro se cambia el criterio de negocio en un solo lugar; se documenta el mismo criterio
  en el comentario de encabezado de ambos SPs para minimizar esa deriva.
- [Modificar un SP con 3 consumidores (`dashboardTicketsCliente`, `dashboardTicketsInterno`,
  `misTicketsInterno`)] → Mitigado por tratarse de un cambio aditivo (nuevo campo de salida, riesgo
  BAJO confirmado con `JKMT_DONDE_SE_USA`); igual requiere que el desarrollador aplique manualmente
  el script en `db-scripts/` y confirme antes de considerar la tarea cerrada.
- [Ícono de "Mi agenda" en el sidebar no confirmado contra el set real de clases `icon-*`] → Mismo
  riesgo ya aceptado por el change hermano `ba-sidebar-dashboards-portal-tickets`; se resuelve
  durante la implementación (confirmar contra el CSS/webfont real antes de compilar), no bloquea
  esta propuesta.

## Open Questions

- Clase exacta del ícono lucide/`icon-*` a usar para "Mi agenda" en el sidebar -- se confirma contra
  el set real durante la implementación (mismo criterio que el change hermano de sidebar); no cambia
  el alcance ni los criterios de aceptación si el ícono elegido difiere del sugerido
  (`icon-calendar-days`).
