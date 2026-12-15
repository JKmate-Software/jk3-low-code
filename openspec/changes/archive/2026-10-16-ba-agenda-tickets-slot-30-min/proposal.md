**Tarea JKmate:** #6360 -- Agenda de tickets: cambiar slots de la grilla de 10 a 30 minutos

## Why

En el formulario `abm/agendaEventoTickets`, la grilla de agenda (FullCalendar) muestra una fila
cada 10 minutos (seis filas por hora), lo que genera una grilla innecesariamente densa para la
granularidad real con la que se agendan los tickets. Se pide que muestre una fila cada 30 minutos
(dos filas por hora).

## What Changes

- El calendario de `abm/agendaEventoTickets` pasa de `slotDuration: "00:10:00"` a
  `slotDuration: "00:30:00"` en la configuración de FullCalendar.
- `minTime`/`maxTime` (rango 07:00-20:00) no cambian.
- Se evalúa si hace falta ajustar `slotLabelInterval` para que las etiquetas de hora sigan
  coincidiendo con el nuevo intervalo de 30 minutos (a criterio del desarrollador al implementar).

## Capabilities

### New Capabilities
- `agendaEventoTickets/intervalo-slots-agenda`: intervalo de filas (slots) de la grilla horaria del
  calendario de agenda de tickets.

### Modified Capabilities
(ninguna — no hay spec previa sobre el intervalo de slots de esta grilla)

## Impact

- Código/formulario afectado: `abm/agendaEventoTickets` (carpeta `170421186-agendaEventoTickets`),
  archivo `eventos/170421186-FORM_SCRIPTS.js`, función `iniciarAgendaEventoTickets()`, config de
  FullCalendar (`slotDuration`, y posiblemente `slotLabelInterval`).
- Tools MCP: ninguna — el evento ya existe, se edita directamente el `.js` (regla de
  `CLAUDE.md`/`AGENTS.md` del formulario). Después de editar igual corresponde correr
  `compilar_y_previsualizar`.
- Cambios de BD: sin cambios de esquema.
- Dependencias nuevas: ninguna.
