## Purpose

Unifica visualmente el header de navegación, el calendario de FullCalendar y los botones de vista
del formulario de agenda de tickets en un único panel, y garantiza que el calendario aproveche el
alto máximo disponible de la pantalla.

## ADDED Requirements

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
El calendario SHALL ocupar el alto máximo disponible de la pantalla sin recortar contenido que
entraría sin scroll; el scroll interno SHALL aparecer únicamente en la grilla horaria (desde
`minTime`) cuando el contenido excede el alto disponible, sin ocultar el encabezado de días ni la
fila "Todo el día".

#### Scenario: El calendario aprovecha el alto disponible sin scroll innecesario
- **WHEN** el contenido del calendario (eventos del día/semana/mes visible) entra completo en el alto
  disponible de la pantalla
- **THEN** el calendario se muestra completo sin mostrar una barra de scroll interna, sin estirarse
  más allá de lo que su propio contenido necesita

#### Scenario: El calendario muestra scroll interno solo cuando hace falta
- **WHEN** el contenido del calendario excede el alto disponible de la pantalla
- **THEN** aparece scroll interno dentro de la grilla horaria del calendario, sin cortar el header de
  navegación, la fila "Todo el día" ni los botones de vista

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
