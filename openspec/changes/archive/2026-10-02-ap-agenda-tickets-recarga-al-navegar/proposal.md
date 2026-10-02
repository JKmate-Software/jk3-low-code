# Proposal

## Why

En la agenda de eventos del portal de tickets (`170421186-agendaEventoTickets`), al avanzar/retroceder
con las flechas (`linkAnterior`/`linkSiguiente`) o al cambiar de vista con los botones
Mensual/Semanal/Diario, el calendario cambia de rango pero sigue mostrando los eventos del rango
anterior (o ninguno): los eventos de la semana/mes/día visible nunca se piden. La recarga está colgada
del callback `datesSet` de FullCalendar v5, pero el formulario carga FullCalendar **v4** local
(`/fullcalendar/*`), donde ese callback no existe y se ignora sin error.

## What Changes

- El calendario (`#calendar`) pide los eventos del rango visible cada vez que ese rango cambia: flechas
  anterior/siguiente y cambio de vista Mensual/Semanal/Diario, además de los disparadores actuales
  (carga inicial, selección de agenda en `GRIDAGENDAS`, grabar y finalizar evento).
- Navegación rápida (varios clics seguidos) no puede dejar pintados eventos de un rango que ya no es el
  visible.
- El título `#dia_actual` se actualiza en toda navegación y cambio de vista (hoy solo con las flechas):
  mes y año en Mensual/Semanal, el día completo en Diario.
- Se quita la opción `datesSet` (inexistente en v4) y el armado manual con
  `removeAllEvents`/`addEventSource`, que además acumulaba fuentes de eventos en cada recarga.

## Capabilities

### New Capabilities
- `agenda_evento_tickets/calendario-eventos-agenda`: carga de los eventos de la agenda seleccionada
  (o del usuario cliente) según el rango visible del calendario y el título del período mostrado.

### Modified Capabilities
<!-- Ninguna: no hay spec previa para este formulario. -->

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`
  (evento de formulario existente; se edita el `.js` directo). `eventos/170421186-170422555-GRIDAGENDAS_SELECCIONFILA.js`
  no cambia: sigue llamando a `window.cargarEventos()`, que se mantiene.
- **Tools MCP para el cambio estructural**: ninguna de estructura (sin controles ni columnas nuevos);
  solo `compilar_y_previsualizar` al terminar.
- **Cambios de BD**: sin cambios de esquema. Se siguen usando sin modificar
  `PROC_GET_EVTOS_X_USUARIO` y `PROC_GET_EVTOS_X_USU_CLIENTE` (no aplica `JKMT_DONDE_SE_USA`).
- **Dependencias nuevas en `dependencias.json`**: ninguna.
