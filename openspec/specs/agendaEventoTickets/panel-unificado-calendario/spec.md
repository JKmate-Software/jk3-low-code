# agendaEventoTickets/panel-unificado-calendario Specification

## Purpose

Unifica visualmente el header de navegación, el calendario de FullCalendar y los botones de vista
del formulario de agenda de tickets en un único panel, y garantiza que el calendario aproveche el
alto máximo disponible de la pantalla.

## Requirements

### Requirement: Panel visual único en la agenda de tickets
El calendario de `abm/agendaEventoTickets` SHALL vivir dentro de un control `PANEL` del sistema
(`panelCalendarioAgenda`, título "Calendario"), con la navegación de fecha (flechas anterior/
siguiente + mes/año, `#navFechaCalendario`) centrada en el `card-header` del panel y los 3 botones
de vista (`#btnVistaMensual`/`#btnVistaSemanal`/`#btnVistaDiaria`) en el slot derecho de ese mismo
header -- en lugar de un `ul.nav` separado y el footer nativo de FullCalendar. El título, la
navegación, el calendario y los botones de vista SHALL percibirse como un único panel visual
coherente (mismo fondo, borde y sombra), tanto en vista mensual, semanal como diaria.

#### Scenario: Vista mensual muestra un panel unificado
- **WHEN** el usuario abre `abm/agendaEventoTickets` y el calendario se renderiza en vista mensual
- **THEN** el título "Calendario", la navegación de fecha, `#calendar` y los 3 botones de vista se
  ven agrupados dentro de un mismo panel visual (`panelCalendarioAgenda`), sin aparecer como
  bloques separados

#### Scenario: Vista semanal y diaria mantienen el panel unificado
- **WHEN** el usuario cambia a vista semanal o diaria usando `#btnVistaSemanal`/`#btnVistaDiaria`
- **THEN** el panel unificado se mantiene (header, calendario y botones de vista siguen agrupados
  visualmente)

### Requirement: Botones de vista en el header sin recorte
Los 3 botones de vista (`#btnVistaMensual`, `#btnVistaSemanal`, `#btnVistaDiaria`), ubicados en el
slot derecho del `card-header` del panel, SHALL mostrarse completos, sin texto ni bordes cortados,
en cualquier vista activa.

#### Scenario: Los 3 botones se ven completos
- **WHEN** el usuario visualiza el header del panel del calendario en `abm/agendaEventoTickets`
- **THEN** los botones "Mensual", "Semanal" y "Diario" se muestran con su texto y bordes completos,
  sin recorte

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

### Requirement: Funcionalidad existente sin regresiones
Los cambios de layout del panel unificado SHALL preservar la funcionalidad existente del calendario:
selección de rango, click en evento y cambio entre vistas mensual/semanal/diaria.

#### Scenario: Selección de rango sigue funcionando
- **WHEN** el usuario selecciona un rango de fechas/horas en el calendario
- **THEN** el comportamiento de selección (apertura de `#modalNuevoEvento` u otro flujo existente) se
  mantiene sin cambios

#### Scenario: Click en evento sigue funcionando
- **WHEN** el usuario hace click en un evento existente del calendario
- **THEN** el comportamiento de apertura/edición del evento se mantiene sin cambios

#### Scenario: Cambio de vista sigue funcionando
- **WHEN** el usuario hace click en `#btnVistaMensual`, `#btnVistaSemanal` o `#btnVistaDiaria`
- **THEN** el calendario cambia correctamente a la vista correspondiente, manteniendo el panel
  unificado y el alto ajustado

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
