## ADDED Requirements

### Requirement: Sin scroll vertical de página entre los paneles Calendario y Agendas
La fila que contiene a `#panelCalendarioAgenda` (col-md-8) y `#panelAgendas` (col-md-4,
`GRIDAGENDAS`) SHALL coordinar el alto de ambos paneles con el cálculo de alto máximo disponible ya
usado por el calendario (`calcularAltoMaximoDisponible()`/`aplicarAlturasDisponibles()`), de forma
que ningún panel exceda ese alto y la página no genere scroll vertical, sin importar la cantidad de
agendas cargadas en `#panelAgendas`.

#### Scenario: Pocas agendas cargadas
- **WHEN** se carga `abm/agendaEventoTickets` con pocas agendas en `#panelAgendas` (su contenido
  natural es menor al alto máximo disponible)
- **THEN** la página no presenta scroll vertical

#### Scenario: Muchas agendas cargadas
- **WHEN** se carga `abm/agendaEventoTickets` con suficientes agendas en `#panelAgendas` como para que
  su contenido natural exceda el alto máximo disponible calculado para el calendario
- **THEN** `#panelAgendas` muestra su propio scroll interno (o un alto limitado equivalente) en vez de
  estirar la fila y generar scroll vertical de la página completa

#### Scenario: No se reintroduce el bug de FullCalendar 4.4.0
- **WHEN** se ajusta el alto de cualquiera de los dos paneles tras la carga inicial del calendario
- **THEN** el ajuste no invoca `calendar.setOption(...)` sobre una instancia de FullCalendar ya creada
