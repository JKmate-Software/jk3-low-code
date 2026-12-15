## Context

`abm/agendaEventoTickets` no tiene ningún archivo CSS propio ni ninguna propiedad de control
destinada a estilos arbitrarios — `form.html`/`form.json` son de solo lectura y se regeneran en cada
compilación, así que cualquier regla CSS nueva tiene que inyectarse desde el único lugar editable
directamente: el evento de formulario ya existente `FORM_SCRIPTS`
(`eventos/170421186-FORM_SCRIPTS.js`). `iniciarAgendaEventoTickets()` (línea 11) se vuelve a invocar
más de una vez en la vida de la página (ver líneas 557 y 564 del mismo archivo: se re-ejecuta tras
grabar/editar un evento), por lo que cualquier inyección en el `<head>` debe ser idempotente. Ver
`proposal.md - Why` para la motivación del cambio.

## Goals / Non-Goals

**Goals:**
- Definir cómo y dónde se inyecta la regla CSS sin tocar `form.html`/`form.json` (solo lectura).
- Garantizar que la inyección sea idempotente ante las re-ejecuciones de `iniciarAgendaEventoTickets()`.

**Non-Goals:**
- No se introduce ningún archivo CSS nuevo en el repositorio ni ninguna propiedad de control — el
  mecanismo queda acotado a este evento de formulario.
- No se toca el comportamiento de `fc-today` ni la lógica de `pintarEventos()`.

## Decisions

- **Inyectar un `<style>` vía jQuery dentro de `iniciarAgendaEventoTickets()`, con guard de
  idempotencia por `id`.** Alternativa descartada: agregar la regla como CSS inline sobre cada celda
  (`$('.fc-sat').css(...)`) en cada `datesSet`/render — se descarta porque FullCalendar re-crea las
  celdas del DOM en cada cambio de vista/rango, obligando a reaplicar el estilo manualmente en cada
  callback; una regla `<style>` global aplica sola sin importar cuántas veces FullCalendar
  reconstruya las celdas.
  ```js
  if ($('#estiloFinDeSemanaCalendario').length === 0) {
      $('<style>', { id: 'estiloFinDeSemanaCalendario' }).text(
          '.fc-sat, .fc-sun { background-color: #f5f5f5; }' +
          '.fc-day-header.fc-sat, .fc-day-header.fc-sun { background-color: #f5f5f5; }'
      ).appendTo('head');
  }
  ```
  El guard por `id` evita duplicar el `<style>` en el `<head>` en cada re-ejecución de
  `iniciarAgendaEventoTickets()`.
- **Color**: usar el mismo gris que aplica FullCalendar v4 a `.fc-today` por defecto
  (`#f5f5f5` en el tema stock) en vez de definir un color nuevo arbitrario — verificar contra el
  color real que renderiza `fc-today` en este formulario antes de fijarlo (puede estar sobrescrito
  por algún CSS global de la plantilla, igual que ya ocurre con la columna de selección de grillas
  mencionada en el comentario de `iniciarAgendaEventoTickets`).
- **No usar `!important`**: los eventos ya pintan su color vía `backgroundColor`/`borderColor`
  inline en `pintarEventos()` (mayor especificidad que una clase), así que no hace falta forzar
  prioridad — un evento de fin de semana sigue viéndose con su color propio sin que la regla de fondo
  de columna lo tape.

## Risks / Trade-offs

- [El gris de `fc-today` podría diferir del gris por defecto de FullCalendar si la plantilla del
  portal (`COD_PLANTILLA_JK3 170424`) trae algún CSS global que lo sobrescriba, igual que ya ocurre
  con la regla de `.datagrid` mencionada en el código existente] → **Verificado** (sin Claude in
  Chrome disponible en esta sesión, se verificó leyendo directamente `/fullcalendar/core/main.css`
  servido por la instancia y `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css`): la plantilla no
  define ninguna regla `.fc-*`, pero el default real de FullCalendar v4 para `.fc-today` es
  `.fc-unthemed td.fc-today { background: #fcf8e3; }` — un crema/amarillo claro, **no** el gris
  `#f5f5f5` que este documento asumía como "tema stock". Consultado el desarrollador, se decidió
  mantener `#f5f5f5` para sábado/domingo de todos modos (gris claro literal, como pide la tarea
  JKmate #6213), aceptando que ya no es exactamente el mismo color que `fc-today` renderiza en este
  formulario — solo el mismo tratamiento conceptual (fondo claro vs. columnas sin resaltar).
