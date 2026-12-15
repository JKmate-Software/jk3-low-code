# misTickets/overlay-carga-componentes Specification

## Purpose

Uso del overlay de carga compartido de "Portal de Tickets" en cada componente de misTickets
(vista de cliente: grilla y banner de actividad reciente) que invoca un webservice, acotado al
contenedor de ese componente.

## Requirements

### Requirement: Overlay de carga en la grilla de misTickets
La función `cargarTickets()` de `170421172-FORM_SCRIPTS.js` (invocada desde el evento
`170421172-FORM_ONLOAD`, y al cambiar filtro u orden) SHALL mostrar el overlay de carga compartido
(`portal_de_tickets/componente-loading-reutilizable`) acotado al contenedor de la grilla antes de
invocar `PROC_GET_TICKETS_CLIENTE_PORTAL`, y SHALL ocultarlo cuando la grilla (control
`CONTROL_FORM_1704280`, pintada vía `CONTROL_FORM_1704280_ONPINTARCELDA`) termina de renderizar el
resultado (éxito o error).

#### Scenario: Carga inicial de la grilla
- **WHEN** se abre `abm/misTickets` y el evento `170421172-FORM_ONLOAD` invoca `cargarTickets()`
- **THEN** el overlay de carga compartido queda visible sobre el contenedor de la grilla, sin
  cubrir el banner de actividad reciente, hasta que `CONTROL_FORM_1704280` termina de pintar el
  resultado

#### Scenario: Recarga de la grilla al cambiar filtro u orden
- **WHEN** el cliente cambia el filtro de estado o el orden (`#CONTROL_FORM_1704278`), disparando
  una nueva llamada a `cargarTickets()`
- **THEN** el overlay de carga compartido se muestra sobre el contenedor de la grilla mientras esa
  nueva llamada a `PROC_GET_TICKETS_CLIENTE_PORTAL` está en curso y se oculta al terminar de
  renderizar

### Requirement: Overlay de carga en el banner de actividad reciente
El evento `170421172-FORM_ONLOAD` SHALL mostrar el overlay de carga compartido acotado al banner
de actividad reciente (`#banner-notificacion`, contiene `#banner-lista`) antes de invocar
`PROC_GET_ACTIVIDAD_RECIENTE`, y SHALL ocultarlo cuando `cargarBanner()` resuelve (éxito o error).

#### Scenario: Carga del banner de actividad reciente
- **WHEN** se abre `abm/misTickets` y el evento `170421172-FORM_ONLOAD` dispara
  `PROC_GET_ACTIVIDAD_RECIENTE`
- **THEN** el overlay de carga compartido queda visible sobre `#banner-notificacion` hasta que la
  llamada resuelve

#### Scenario: Componentes de misTickets cargan de forma independiente
- **WHEN** se abre `abm/misTickets` y el evento `170421172-FORM_ONLOAD` dispara sus 2 llamadas
  (`PROC_GET_ACTIVIDAD_RECIENTE` y `cargarTickets()`), resolviendo cada una en un momento distinto
- **THEN** cada uno de los 2 componentes (banner, grilla) oculta su propio overlay apenas resuelve
  su llamada correspondiente, sin esperar a que la otra termine
