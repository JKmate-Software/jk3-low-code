# dashboardTicketsInterno/overlay-carga-componentes Specification

## Purpose

Uso del overlay de carga compartido de "Portal de Tickets" en cada componente del dashboard
interno de tickets, acotado al contenedor de ese componente mientras se resuelve su webservice
correspondiente.

## Requirements

### Requirement: Overlay de carga en el panel de stat cards
El evento `170421174-FORM_ONLOAD` de `abm/dashboardTicketsInterno` SHALL mostrar el overlay de
carga compartido (`portal_de_tickets/componente-loading-reutilizable`) acotado al panel de stat
cards antes de invocar `PROC_GET_DASH_TICKETS_INICIO`, y SHALL ocultarlo cuando
`cargarEstadisticasDashboard()` resuelve (éxito o error).

#### Scenario: Carga del panel de stat cards
- **WHEN** se abre `abm/dashboardTicketsInterno` y el evento `170421174-FORM_ONLOAD` dispara
  `PROC_GET_DASH_TICKETS_INICIO`
- **THEN** el overlay de carga compartido queda visible sobre el panel que contiene
  `#stat-total-tickets`, `#stat-tickets-pendientes`, `#stat-sin-asignar`, `#stat-finalizados`,
  `#stat-presupuesto-aprobado`, `#stat-agendados` y `#stat-cancelados` hasta que la llamada
  resuelve, sin cubrir el resto del formulario

### Requirement: Overlay de carga en el panel de pendientes por responsable
El mismo evento SHALL mostrar el overlay de carga compartido acotado al panel "Pendientes por
responsable" (`#CONTROL_FORM_17042129`, contiene `#pendientes-responsable-lista`) antes de invocar
`PROC_GET_PEND_X_RESP`, y SHALL ocultarlo cuando `pendientesPorResponsable()` resuelve (éxito o
error).

#### Scenario: Carga del panel de pendientes por responsable
- **WHEN** se abre `abm/dashboardTicketsInterno` y el evento `170421174-FORM_ONLOAD` dispara
  `PROC_GET_PEND_X_RESP`
- **THEN** el overlay de carga compartido queda visible sobre `#CONTROL_FORM_17042129` hasta que la
  llamada resuelve, sin cubrir el panel de "Actividad reciente" ni otros componentes del dashboard

### Requirement: Overlay de carga en el gráfico de prioridades
El mismo evento SHALL mostrar el overlay de carga compartido acotado al contenedor del gráfico de
prioridades (`#CONTROL_FORM_17042270`, contiene `#grafico-prioridades`) antes de invocar
`PROC_GET_CANT_X_PRIORIDAD`, y SHALL ocultarlo cuando `GraficoPrioridades.actualizar()` resuelve
(éxito o error).

#### Scenario: Carga del gráfico de prioridades
- **WHEN** se abre `abm/dashboardTicketsInterno` y el evento `170421174-FORM_ONLOAD` dispara
  `PROC_GET_CANT_X_PRIORIDAD`
- **THEN** el overlay de carga compartido queda visible sobre `#CONTROL_FORM_17042270` hasta que la
  llamada resuelve

### Requirement: Overlay de carga en el panel de actividad reciente
El mismo evento SHALL mostrar el overlay de carga compartido acotado al panel "Actividad reciente"
(`#CONTROL_FORM_17042128`, contiene `#actividad-reciente-lista` -- distinto del panel de
"Pendientes por responsable") antes de invocar `PROC_GET_ACTIVIDAD_RECIENTE`, y SHALL ocultarlo
cuando `cargarActividadReciente()` resuelve (éxito o error).

#### Scenario: Carga del panel de actividad reciente
- **WHEN** se abre `abm/dashboardTicketsInterno` y el evento `170421174-FORM_ONLOAD` dispara
  `PROC_GET_ACTIVIDAD_RECIENTE`
- **THEN** el overlay de carga compartido queda visible sobre `#CONTROL_FORM_17042128` hasta que la
  llamada resuelve, sin afectar el panel de "Pendientes por responsable"

### Requirement: Overlay de carga en el panel de alertas operativas
El mismo evento SHALL mostrar el overlay de carga compartido acotado al panel de alertas
operativas (contiene `#alertas-operativas-lista`) antes de invocar `PROC_GET_ALERTAS_OPERATIVAS`, y
SHALL ocultarlo cuando `cargarAlertasOperativas()` resuelve (éxito o error).

#### Scenario: Carga del panel de alertas operativas
- **WHEN** se abre `abm/dashboardTicketsInterno` y el evento `170421174-FORM_ONLOAD` dispara
  `PROC_GET_ALERTAS_OPERATIVAS`
- **THEN** el overlay de carga compartido queda visible sobre el panel que contiene
  `#alertas-operativas-lista` hasta que la llamada resuelve

### Requirement: Overlay de carga en el carrusel de novedades
El mismo evento SHALL mostrar el overlay de carga compartido acotado al carrusel de novedades
(`#carrusel-noticias`) antes de invocar `HD_GET_TODOS_ARTICULOS`, y SHALL ocultarlo cuando
`carrouselNovedades()` resuelve (éxito o error).

#### Scenario: Carga del carrusel de novedades
- **WHEN** se abre `abm/dashboardTicketsInterno` y el evento `170421174-FORM_ONLOAD` dispara
  `HD_GET_TODOS_ARTICULOS`
- **THEN** el overlay de carga compartido queda visible sobre `#carrusel-noticias` hasta que la
  llamada resuelve

#### Scenario: Componentes del dashboard interno cargan de forma independiente
- **WHEN** se abre `abm/dashboardTicketsInterno` y el evento `170421174-FORM_ONLOAD` dispara sus 6
  llamadas en paralelo, resolviendo cada una en un momento distinto
- **THEN** cada uno de los 6 componentes (stat cards, pendientes por responsable, gráfico de
  prioridades, actividad reciente, alertas operativas, carrusel de novedades) oculta su propio
  overlay apenas resuelve su llamada correspondiente, sin esperar a que las demás terminen
