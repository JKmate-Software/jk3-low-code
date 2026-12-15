# agendaEventoTickets/overlay-carga-componentes Specification

## Purpose

Uso del overlay de carga compartido de "Portal de Tickets" en los componentes de
`abm/agendaEventoTickets` que invocan un webservice, acotado al contenedor de ese componente.

## ADDED Requirements

### Requirement: Overlay de carga en el calendario
La función `obtenerEventos(fetchInfo, successCallback, failureCallback)` de
`170421186-FORM_SCRIPTS.js` (fuente de eventos de FullCalendar, invocada en el render inicial y en
cada cambio de rango visible -- mes/semana/día, prev/next) SHALL mostrar el overlay de carga
compartido (`portal_de_tickets/componente-loading-reutilizable`) acotado a `#calendar` antes de
invocar `PROC_GET_EVTOS_X_USUARIO`/`PROC_GET_EVTOS_X_USU_CLIENTE` (según el usuario sea cliente o
no), y SHALL ocultarlo apenas la llamada resuelve (éxito, error, o la rama sin agenda seleccionada
que resuelve sin llamar al webservice).

#### Scenario: Carga inicial del calendario
- **WHEN** se abre `abm/agendaEventoTickets` y FullCalendar invoca `obtenerEventos()` por primera
  vez
- **THEN** el overlay de carga compartido queda visible sobre `#calendar` hasta que la llamada
  correspondiente resuelve

#### Scenario: Recarga del calendario al navegar de mes/vista
- **WHEN** el usuario navega a otro mes/semana/día o cambia de agenda seleccionada, y FullCalendar
  vuelve a invocar `obtenerEventos()`
- **THEN** el overlay de carga compartido se muestra sobre `#calendar` mientras esa nueva llamada
  está en curso y se oculta al resolver

### Requirement: Overlay de carga "caballo" en la grilla de agendas disponibles
La función `cargarAgendasDeCrear(callback)` SHALL mostrar el overlay de carga compartido (variante
"caballo" por tratarse de una grilla) acotado al wrapper `#_GRID_GRIDAGENDAS` antes de invocar
`PROC_GET_AGENDA_EVENT_DE_CREAR`, y SHALL ocultarlo cuando `FuncionesGrillas.llenarGrilla("GRIDAGENDAS",
...)` termina de pintar el resultado (éxito o error).

#### Scenario: Carga de la grilla de agendas disponibles
- **WHEN** se abre `abm/agendaEventoTickets` y se invoca `cargarAgendasDeCrear()`
- **THEN** el overlay "caballo" queda visible sobre el área de resultados de `GRIDAGENDAS`, sin
  tapar el header de la grilla, hasta que la llamada resuelve

#### Scenario: Calendario y grilla de agendas cargan de forma independiente
- **WHEN** se abre `abm/agendaEventoTickets` y se disparan en paralelo la carga del calendario y la
  carga de la grilla de agendas, resolviendo cada una en un momento distinto
- **THEN** cada uno de los 2 componentes oculta su propio overlay apenas resuelve su llamada
  correspondiente, sin esperar a que el otro termine
