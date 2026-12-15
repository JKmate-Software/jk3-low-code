**Tarea JKmate:** #6213 -- Pintar columnas de sábado y domingo en gris claro - agendaEventoTickets

## Why

En el calendario de `abm/agendaEventoTickets` hoy no hay ninguna distinción visual entre los días de
semana y el fin de semana — solo el día actual se resalta (comportamiento nativo de FullCalendar v4,
clase `fc-today`). Para ubicar rápido el fin de semana al planificar eventos, conviene darle el mismo
tratamiento visual (gris claro) que ya tiene el día actual.

## What Changes

- Agregar una regla CSS propia del formulario que pinte con gris claro las columnas de sábado y
  domingo del calendario (`CONTROL_CALENDARIO_MODAL`, FullCalendar v4), tanto en la cabecera como en
  el área de contenido, en las tres vistas disponibles (semanal, mensual, diaria).
- El gris debe ser visualmente coherente con el que ya aplica FullCalendar a `fc-today`, sin modificar
  el estilo de esa columna.
- Los eventos agendados en sábado/domingo deben seguir mostrando su color propio (no deben quedar
  tapados por el fondo gris de la columna).

## Capabilities

### New Capabilities
- `agendaEventoTickets/resaltar-fin-de-semana-calendario`: resalta visualmente (fondo gris claro) las
  columnas de sábado y domingo del calendario de `abm/agendaEventoTickets`, en línea con el
  tratamiento que ya recibe la columna del día actual.

### Modified Capabilities
(ninguna — no cambia el comportamiento de `agendaEventoTickets/color-evento-ticket-finalizado` ni de
ninguna otra capability existente, es una capability nueva y puramente visual)

## Impact

- **Código/formulario afectado**: `abm/agendaEventoTickets`
  (`JK3-ADA/Forms/170421186-agendaEventoTickets/`), evento de formulario `FORM_SCRIPTS`
  (`eventos/170421186-FORM_SCRIPTS.js`, función `iniciarAgendaEventoTickets`), control
  `CONTROL_CALENDARIO_MODAL` (`COD_PROCESO_SISTEMA_CONTROL = 170422551`, HTML embebido con
  FullCalendar v4). Edición directa del `.js` ya existente — no requiere tools MCP de estructura
  (no se crea/modifica ningún control ni columna de grilla).
- **BD**: sin cambios de esquema — es un cambio puramente visual (CSS), no toca procedures, tablas ni
  webservices.
- **Dependencias nuevas**: ninguna — no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
