# agendaEventoTickets/resaltar-fin-de-semana-calendario Specification

## Purpose

Resalta visualmente las columnas de sábado y domingo del calendario de `abm/agendaEventoTickets` con
el mismo tratamiento de fondo gris claro que ya recibe la columna del día actual, para ubicar el fin
de semana de un vistazo al planificar eventos.

## Requirements

### Requirement: Fondo gris claro en columnas de sábado y domingo

En el calendario de `abm/agendaEventoTickets` (control `CONTROL_CALENDARIO_MODAL`,
`COD_PROCESO_SISTEMA_CONTROL = 170422551`, HTML embebido con FullCalendar v4, inicializado en
`iniciarAgendaEventoTickets()` dentro de `eventos/170421186-FORM_SCRIPTS.js`), las columnas
correspondientes a sábado y domingo SHALL mostrarse con un fondo gris claro, visualmente coherente
con el gris que FullCalendar ya aplica a la columna del día actual (clase `fc-today`), en las celdas
de cabecera y de contenido.

#### Scenario: Vista semanal con fin de semana visible
- **WHEN** se abre `abm/agendaEventoTickets` con la vista semanal (`timeGridWeek`, vista por defecto)
- **THEN** las columnas de sábado y domingo muestran fondo gris claro tanto en la fila de cabecera
  (nombre del día) como en el área de franjas horarias debajo

#### Scenario: Vista mensual
- **WHEN** se cambia a la vista mensual (`dayGridMonth`, botón "Mensual")
- **THEN** las celdas correspondientes a sábado y domingo del mes mostrado tienen fondo gris claro

#### Scenario: Vista diaria sobre un sábado o domingo
- **WHEN** se cambia a la vista diaria (`timeGridDay`, botón "Diario") y el día mostrado es sábado o
  domingo
- **THEN** esa columna muestra fondo gris claro

#### Scenario: Día actual no se ve afectado
- **WHEN** el día actual es sábado o domingo
- **THEN** la columna de `fc-today` conserva exactamente su apariencia actual (no cambia de color ni
  se altera por la nueva regla de fin de semana)

### Requirement: Eventos de fin de semana conservan su color propio

Un evento agendado en sábado o domingo SHALL seguir mostrándose con el color que ya le asigna
`pintarEventos()` en `eventos/170421186-FORM_SCRIPTS.js` (verde si `REALIZADO = 1`, gris oscuro si
`TICKET_FINALIZADO = 1`, o el color de la agenda `COLOR`), sin quedar tapado ni alterado por el fondo
gris de la columna de fin de semana.

#### Scenario: Evento agendado un sábado
- **WHEN** existe un evento en `EVENTOS` con `FECHA_HORA_INICIO` un día sábado
- **THEN** el evento se muestra en el calendario con su `backgroundColor`/`borderColor` normales,
  perfectamente visible sobre el fondo gris de la columna
