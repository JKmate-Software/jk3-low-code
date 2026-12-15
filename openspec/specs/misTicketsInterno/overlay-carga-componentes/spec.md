# misTicketsInterno/overlay-carga-componentes Specification

## Purpose

Uso del overlay de carga compartido de "Portal de Tickets" en cada componente de misTicketsInterno
(grilla, panel de stat cards y banner de actividad reciente) que invoca un webservice, acotado al
contenedor de ese componente.

## Requirements

### Requirement: Overlay de carga en la grilla de misTicketsInterno
La función `cargarTickets()` de `170421179-FORM_SCRIPTS.js` (invocada desde el evento
`170421179-FORM_ONLOAD` y re-invocada al cambiar filtros o navegar de página con
`BTN_PAGINADOR_ANTERIOR_CLICK`/`BTN_PAGINADOR_SIGUIENTE_CLICK`) SHALL mostrar el overlay de carga
compartido (`portal_de_tickets/componente-loading-reutilizable`) acotado al contenedor de la
grilla antes de invocar `PROC_GET_TICKETS_ADMIN_PORTAL`, y SHALL ocultarlo cuando
`renderizarGrillaTickets()` termina de pintar el resultado (éxito o error).

#### Scenario: Carga inicial de la grilla
- **WHEN** se abre `abm/misTicketsInterno` y el evento `170421179-FORM_ONLOAD` invoca
  `cargarTickets()`
- **THEN** el overlay de carga compartido queda visible sobre el contenedor de la grilla, sin
  cubrir el panel de stat cards ni el banner de actividad reciente, hasta que
  `renderizarGrillaTickets()` termina de pintar el resultado

#### Scenario: Recarga de la grilla al cambiar filtros o paginar
- **WHEN** el usuario cambia un filtro (ej. `SELECT_RESPONSABLE_ONSELECTITEM`,
  `SELECT_PRIORIDAD_ONSELECTITEM`) o hace clic en `BTN_PAGINADOR_ANTERIOR_CLICK`/
  `BTN_PAGINADOR_SIGUIENTE_CLICK`, disparando una nueva llamada a `cargarTickets()`
- **THEN** el overlay de carga compartido se muestra sobre el contenedor de la grilla mientras esa
  nueva llamada a `PROC_GET_TICKETS_ADMIN_PORTAL` está en curso y se oculta al terminar de
  renderizar

### Requirement: Overlay de carga en el panel de stat cards
El evento `170421179-FORM_ONLOAD` SHALL mostrar el overlay de carga compartido acotado al panel de
stat cards antes de invocar `PROC_GET_DASH_TICKETS_ADMIN`, y SHALL ocultarlo cuando
`cargarEstadisticasDashboard()` resuelve (éxito o error).

#### Scenario: Carga del panel de stat cards
- **WHEN** se abre `abm/misTicketsInterno` y el evento `170421179-FORM_ONLOAD` dispara
  `PROC_GET_DASH_TICKETS_ADMIN`
- **THEN** el overlay de carga compartido queda visible sobre el panel que contiene
  `#stat-presupuesto-pendiente`, `#stat-sin-movimiento`, `#stat-nuevos`, `#stat-cerrados-semana` y
  `#stat-por-agendar` hasta que la llamada resuelve, sin cubrir la grilla ni el banner

### Requirement: Overlay de carga en el banner de actividad reciente
El mismo evento SHALL mostrar el overlay de carga compartido acotado al banner de actividad
reciente (`#banner-notificacion`, contiene `#banner-lista`) antes de invocar
`PROC_GET_ACTIVIDAD_RECIENTE`, y SHALL ocultarlo cuando `cargarBanner()` resuelve (éxito o error).

#### Scenario: Carga del banner de actividad reciente
- **WHEN** se abre `abm/misTicketsInterno` y el evento `170421179-FORM_ONLOAD` dispara
  `PROC_GET_ACTIVIDAD_RECIENTE`
- **THEN** el overlay de carga compartido queda visible sobre `#banner-notificacion` hasta que la
  llamada resuelve

#### Scenario: Componentes de misTicketsInterno cargan de forma independiente
- **WHEN** se abre `abm/misTicketsInterno` y el evento `170421179-FORM_ONLOAD` dispara sus 3
  llamadas (`cargarTickets()`, `PROC_GET_DASH_TICKETS_ADMIN`, `PROC_GET_ACTIVIDAD_RECIENTE`),
  resolviendo cada una en un momento distinto
- **THEN** cada uno de los 3 componentes (grilla, stat cards, banner) oculta su propio overlay
  apenas resuelve su llamada correspondiente, sin esperar a que las demás terminen
