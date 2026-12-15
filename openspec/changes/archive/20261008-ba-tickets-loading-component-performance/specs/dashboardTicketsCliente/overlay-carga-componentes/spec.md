## Purpose

Uso del overlay de carga compartido de "Portal de Tickets" en cada componente del dashboard de
cliente de tickets, acotado al contenedor de ese componente mientras se resuelve su webservice
correspondiente.

## ADDED Requirements

### Requirement: Overlay de carga en el panel de stat cards
El evento `170421167-FORM_onLoad` de `abm/dashboardTicketsCliente` SHALL mostrar el overlay de
carga compartido (`portal_de_tickets/componente-loading-reutilizable`) acotado al panel de stat
cards antes de invocar `getDashTicketsResumen`, y SHALL ocultarlo cuando
`cargarEstadisticasDashboard()` resuelve (éxito o error).

#### Scenario: Carga del panel de stat cards
- **WHEN** se abre `abm/dashboardTicketsCliente` y el evento `170421167-FORM_onLoad` dispara
  `getDashTicketsResumen`
- **THEN** el overlay de carga compartido queda visible sobre el panel que contiene
  `#stat_tickets_abiertos`, `#stat_tickets_en_progreso`, `#stat_monto_pendiente`,
  `#stat_facturas_vencidas`, `#stat_presupuestos`, `#stat_tickets_cerrados` y
  `#stat_presupuestos_aprobados` hasta que la llamada resuelve, sin cubrir el resto del formulario

### Requirement: Overlay de carga en el panel de presupuesto
El mismo evento SHALL mostrar el overlay de carga compartido acotado al panel de presupuesto
(contiene `#badge-pendientes-presupuesto`/`#badge-aprobados`) antes de invocar
`getDashPresupuestoCliente`, y SHALL ocultarlo cuando `cargarPresupuestoCliente()` resuelve (éxito
o error).

#### Scenario: Carga del panel de presupuesto
- **WHEN** se abre `abm/dashboardTicketsCliente` y el evento `170421167-FORM_onLoad` dispara
  `getDashPresupuestoCliente`
- **THEN** el overlay de carga compartido queda visible sobre el panel que contiene
  `#badge-pendientes-presupuesto` y `#badge-aprobados` hasta que la llamada resuelve, sin cubrir el
  panel de stat cards

### Requirement: Overlay de carga en el carrusel de novedades
El mismo evento SHALL mostrar el overlay de carga compartido acotado al carrusel de novedades
(`#carrusel-noticias`) antes de invocar `HD_GET_ARTICULOS_XCAT`, y SHALL ocultarlo cuando
`carrouselNovedades()` resuelve (éxito o error).

#### Scenario: Carga del carrusel de novedades
- **WHEN** se abre `abm/dashboardTicketsCliente` y el evento `170421167-FORM_onLoad` dispara
  `HD_GET_ARTICULOS_XCAT`
- **THEN** el overlay de carga compartido queda visible sobre `#carrusel-noticias` hasta que la
  llamada resuelve

#### Scenario: Componentes del dashboard de cliente cargan de forma independiente
- **WHEN** se abre `abm/dashboardTicketsCliente` y el evento `170421167-FORM_onLoad` dispara sus 3
  llamadas, resolviendo cada una en un momento distinto
- **THEN** cada uno de los 3 componentes (stat cards, presupuesto, carrusel de novedades) oculta su
  propio overlay apenas resuelve su llamada correspondiente, sin esperar a que las demás terminen
