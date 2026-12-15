**Tarea JKmate:** #6842 -- Ajustar font-size de eventos y anchos de columnas en calendario de agendaEventoTickets

## Why

Los textos de cada evento del calendario de `abm/agendaEventoTickets` (identificador, fecha,
responsable, descripción) se perciben demasiado grandes en relación al espacio disponible del
panel, y la proporción actual entre el panel de calendario y el panel de agendas (`col-md-8`/
`col-md-4`) deja poco lugar al panel de agendas. Son dos ajustes de estilo puntuales, sin impacto
en la lógica ni en los datos.

## What Changes

- Los elementos `.fc-event-responsable`, `.fc-event-descripcion`, `.fc-event-id` y
  `.fc-event-fecha` del calendario pasan a `font-size: 0.75rem`.
- El panel de calendario (`#panelCalendarioAgenda`) pasa de `col-md-8` a `col-md-9`, y el panel de
  agendas (`#panelAgendas`) pasa de `col-md-4` a `col-md-3`.
- No se modifica ninguna otra regla de estilo ni lógica existente del calendario/agenda.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `agendaEventoTickets/jerarquia-visual-contenido-evento`: agrega el tamaño de fuente
  (`font-size: 0.75rem`) de los bloques de identificador, fecha, responsable y descripción dentro
  de cada evento, sin alterar su estructura ni el orden ya definido.
- `agendaEventoTickets/panel-unificado-calendario`: cambia la proporción de columnas entre
  `#panelCalendarioAgenda` (de `col-md-8` a `col-md-9`) y `#panelAgendas` (de `col-md-4` a
  `col-md-3`); el resto de los requisitos de ese panel (scroll interno, topes de alto, etc.) no
  cambia.

## Impact

- Código/formulario afectado: `abm/agendaEventoTickets` -- CSS de `.fc-event-responsable`,
  `.fc-event-descripcion`, `.fc-event-id`, `.fc-event-fecha` y propiedad `RESPONSIVE` de los
  controles `panelCalendarioAgenda` y `panelAgendas`.
- Tools MCP para el cambio estructural: `modificar_control` (propiedad `RESPONSIVE` de
  `panelCalendarioAgenda` y `panelAgendas`); el ajuste de `font-size` se aplica en el CSS/JS de
  evento ya existente (`eventos/170421186-FORM_SCRIPTS.js` u hoja de estilos del formulario, según
  dónde esté declarado hoy `.fc-event-*`).
- Cambios de BD: sin cambios de esquema.
- Dependencias nuevas a declarar en `dependencias.json`: ninguna.
