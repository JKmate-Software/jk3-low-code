# dashboard_desarrollo/overlay-carga-componentes Specification

## Purpose

Uso del overlay de carga compartido de "Portal de Tickets" en cada panel de
`abm/dashboardDesarrollo` que invoca un webservice on-load, acotado al contenedor de ese panel.

## ADDED Requirements

### Requirement: Overlay de carga en el panel de resumen del día
El evento `170421184-FORM_ONLOAD` SHALL mostrar el overlay de carga compartido
(`portal_de_tickets/componente-loading-reutilizable`) acotado a `#HTMLBOX_STATS_HOY` antes de
invocar `PROC_GET_DASH_DES_RESUMEN`, y SHALL ocultarlo cuando `pintarResumenHoy()` resuelve (éxito
o error).

#### Scenario: Carga del resumen del día
- **WHEN** se abre `abm/dashboardDesarrollo` y el evento `170421184-FORM_ONLOAD` dispara
  `PROC_GET_DASH_DES_RESUMEN`
- **THEN** el overlay de carga compartido queda visible sobre `#HTMLBOX_STATS_HOY` (las 3 cards de
  tickets/tareas cerrados y tickets creados hoy) hasta que la llamada resuelve

### Requirement: Overlay de carga en el panel de reconocimiento de la semana
El mismo evento SHALL mostrar el overlay de carga compartido acotado a
`#HTMLBOX_RECONOCIMIENTO_SEMANA` antes de invocar `PROC_GET_DASH_DES_RECONOC`, y SHALL ocultarlo
cuando `pintarReconocimientoSemana()` resuelve (éxito o error).

#### Scenario: Carga del reconocimiento de la semana
- **WHEN** se abre `abm/dashboardDesarrollo` y el evento `170421184-FORM_ONLOAD` dispara
  `PROC_GET_DASH_DES_RECONOC`
- **THEN** el overlay de carga compartido queda visible sobre `#HTMLBOX_RECONOCIMIENTO_SEMANA`
  hasta que la llamada resuelve

### Requirement: Overlay de carga en el gráfico de tendencia de 7 días
El mismo evento SHALL mostrar el overlay de carga compartido acotado a `#HTMLBOX_TENDENCIA_7D`
antes de invocar `PROC_GET_DASH_DES_TENDENCIA`, y SHALL ocultarlo cuando
`iniciarGraficoTendencia7d()` resuelve (éxito o error).

#### Scenario: Carga del gráfico de tendencia
- **WHEN** se abre `abm/dashboardDesarrollo` y el evento `170421184-FORM_ONLOAD` dispara
  `PROC_GET_DASH_DES_TENDENCIA`
- **THEN** el overlay de carga compartido queda visible sobre `#HTMLBOX_TENDENCIA_7D` (el canvas
  `#cerradosVsCreadosChart`) hasta que la llamada resuelve

### Requirement: Overlay de carga en el gráfico de tiempo de resolución
El mismo evento SHALL mostrar el overlay de carga compartido acotado a
`#HTMLBOX_TIEMPO_RESOLUCION` antes de invocar `PROC_GET_DASH_DES_TIEMPO_RES`, y SHALL ocultarlo
cuando `iniciarGraficoTiempoResolucion()` resuelve (éxito o error).

#### Scenario: Carga del gráfico de tiempo de resolución
- **WHEN** se abre `abm/dashboardDesarrollo` y el evento `170421184-FORM_ONLOAD` dispara
  `PROC_GET_DASH_DES_TIEMPO_RES`
- **THEN** el overlay de carga compartido queda visible sobre `#HTMLBOX_TIEMPO_RESOLUCION` (el
  canvas `#tiempoResolucionChart`) hasta que la llamada resuelve

### Requirement: Overlay de carga en el panel de salud del backlog
El mismo evento SHALL mostrar el overlay de carga compartido acotado a `#HTMLBOX_SALUD_BACKLOG`
antes de invocar `PROC_GET_DASH_DES_BACKLOG`, y SHALL ocultarlo cuando `pintarSaludBacklog()`
resuelve (éxito o error).

#### Scenario: Carga de la salud del backlog
- **WHEN** se abre `abm/dashboardDesarrollo` y el evento `170421184-FORM_ONLOAD` dispara
  `PROC_GET_DASH_DES_BACKLOG`
- **THEN** el overlay de carga compartido queda visible sobre `#HTMLBOX_SALUD_BACKLOG` hasta que la
  llamada resuelve

### Requirement: Overlay de carga en el panel de calidad
El mismo evento SHALL mostrar el overlay de carga compartido acotado a `#HTMLBOX_CALIDAD` antes de
invocar `PROC_GET_DASH_DES_CALIDAD`, y SHALL ocultarlo cuando `pintarCalidad()` resuelve (éxito o
error).

#### Scenario: Carga del panel de calidad
- **WHEN** se abre `abm/dashboardDesarrollo` y el evento `170421184-FORM_ONLOAD` dispara
  `PROC_GET_DASH_DES_CALIDAD`
- **THEN** el overlay de carga compartido queda visible sobre `#HTMLBOX_CALIDAD` hasta que la
  llamada resuelve

#### Scenario: Los 6 paneles cargan de forma independiente
- **WHEN** se abre `abm/dashboardDesarrollo` y el evento `170421184-FORM_ONLOAD` dispara sus 6
  llamadas, resolviendo cada una en un momento distinto
- **THEN** cada uno de los 6 paneles oculta su propio overlay apenas resuelve su llamada
  correspondiente, sin esperar a que las demás terminen
