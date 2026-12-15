# agendaEventoTickets/intervalo-slots-agenda Specification

## Purpose

Define el intervalo de tiempo que representa cada fila de la grilla horaria del calendario de
agenda de tickets, en las vistas semanal y diaria.

## Requirements

### Requirement: Intervalo de 30 minutos por fila
En el calendario de `abm/agendaEventoTickets` (control `CONTROL_CALENDARIO_MODAL`, HTML embebido
con FullCalendar, inicializado en `iniciarAgendaEventoTickets()` de
`eventos/170421186-FORM_SCRIPTS.js`), la grilla horaria de las vistas semanal (`timeGridWeek`) y
diaria (`timeGridDay`) SHALL mostrar una fila cada 30 minutos (`slotDuration: "00:30:00"`) entre
`minTime` (`"07:00:00"`) y `maxTime` (`"20:00:00"`), en lugar de una fila cada 10 minutos.

#### Scenario: Vista semanal con filas de 30 minutos
- **WHEN** el usuario abre la agenda de tickets en vista semanal
- **THEN** la grilla horaria muestra una fila por cada intervalo de 30 minutos (07:00, 07:30,
  08:00, ..., 20:00), sin filas intermedias cada 10 minutos

#### Scenario: Vista diaria con filas de 30 minutos
- **WHEN** el usuario abre la agenda de tickets en vista diaria
- **THEN** la grilla horaria muestra la misma cadencia de 30 minutos que la vista semanal, entre
  `minTime` y `maxTime`

#### Scenario: Selección y creación de eventos sigue funcionando
- **WHEN** el usuario selecciona un rango de tiempo sobre la grilla para crear un evento
- **THEN** la selección y la creación del evento funcionan igual que antes del cambio de
  `slotDuration`, sin errores ni comportamiento distinto
