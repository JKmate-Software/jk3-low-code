## MODIFIED Requirements

### Requirement: Sin scroll vertical de página entre los paneles Calendario y Agendas
`#panelCalendarioAgenda` (col-md-9) y `#panelAgendas` (col-md-3, `GRIDAGENDAS`) SHALL limitar cada uno
su propio contenido scrolleable a un tope fijo (`max-height: 66vh` en la grilla horaria del calendario,
`max-height: 70vh` en `.dataTables_scrollBody` de `#panelAgendas`), de forma independiente entre sí --
ya no coordinan su alto en base a un cálculo dinámico compartido. En pantallas de resolución chica
(ancho de viewport 1366px o menos) esos topes SHALL bajar a `50vh` y `53vh` respectivamente.

#### Scenario: Pocas agendas cargadas
- **WHEN** se carga `abm/agendaEventoTickets` con pocas agendas en `#panelAgendas` (su contenido
  natural es menor al tope vigente)
- **THEN** `#panelAgendas` no presenta scroll interno

#### Scenario: Muchas agendas cargadas
- **WHEN** se carga `abm/agendaEventoTickets` con suficientes agendas en `#panelAgendas` como para que
  su contenido natural exceda el tope vigente
- **THEN** `#panelAgendas` muestra su propio scroll interno dentro de `.dataTables_scrollBody`, sin
  scrollear el `card-header` del panel ni el encabezado de columnas de la grilla
  (`.dataTables_scrollHead`)

#### Scenario: Pantalla de resolución chica reduce el tope de #panelAgendas
- **WHEN** el viewport tiene 1366px de ancho o menos
- **THEN** el tope de `.dataTables_scrollBody` es `max-height: 53vh` en vez de `70vh`

#### Scenario: No se reintroduce el bug de FullCalendar 4.4.0
- **WHEN** se aplica el tope de alto a cualquiera de los dos paneles
- **THEN** el ajuste no invoca `calendar.setOption(...)` sobre una instancia de FullCalendar ya creada
  (es CSS puro, sin JS que recalcule ni reconfigure el calendario)

#### Scenario: Proporción de columnas entre calendario y agendas
- **WHEN** se carga `abm/agendaEventoTickets`
- **THEN** `#panelCalendarioAgenda` ocupa `col-md-9` y `#panelAgendas` ocupa `col-md-3`, en vez de
  `col-md-8`/`col-md-4`
