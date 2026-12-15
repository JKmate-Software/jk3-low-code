## MODIFIED Requirements

### Requirement: Alto del calendario ajustado al espacio disponible
El calendario SHALL limitar su grilla horaria (`.fc-scroller.fc-time-grid-container`, desde
`minTime`) a un tope fijo de `max-height: 66vh`, con scroll interno propio cuando el contenido excede
ese tope, sin ocultar el encabezado de días ni la fila "Todo el día" (ambos fuera de ese contenedor,
no scrollean). A diferencia del comportamiento anterior, el tope ya no se calcula dinámicamente según
el alto disponible de la ventana -- es un valor fijo en CSS. En pantallas de resolución chica (ancho de
viewport 1366px o menos, ej. notebooks con 1366x768) el tope SHALL bajar a `max-height: 50vh`, para
dejar más lugar al resto de la página.

#### Scenario: El calendario aprovecha el alto disponible sin scroll innecesario
- **WHEN** el contenido del calendario (eventos del día/semana/mes visible) entra completo dentro del
  tope vigente (66% del alto de la ventana en pantallas normales, 50% en pantallas de 1366px de ancho
  o menos)
- **THEN** el calendario se muestra completo sin mostrar una barra de scroll interna

#### Scenario: El calendario muestra scroll interno solo cuando hace falta
- **WHEN** el contenido del calendario excede el tope vigente
- **THEN** aparece scroll interno dentro de la grilla horaria del calendario, sin cortar el header de
  navegación, la fila "Todo el día" ni los botones de vista

#### Scenario: Pantalla de resolución chica reduce el tope del calendario
- **WHEN** el viewport tiene 1366px de ancho o menos
- **THEN** el tope de `.fc-scroller.fc-time-grid-container` es `max-height: 50vh` en vez de `66vh`

### Requirement: Sin scroll vertical de página entre los paneles Calendario y Agendas
`#panelCalendarioAgenda` (col-md-8) y `#panelAgendas` (col-md-4, `GRIDAGENDAS`) SHALL limitar cada uno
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
