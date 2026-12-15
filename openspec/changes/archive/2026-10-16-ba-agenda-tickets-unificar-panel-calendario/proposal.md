**Tarea JKmate:** #6362 -- Agenda de tickets: unificar panel visual y maximizar alto del calendario

## Why

En `abm/agendaEventoTickets`, el header de navegación (flechas + título de mes/día), el calendario
de FullCalendar v4 y los botones de vista (Mensual/Semanal/Diario) se perciben hoy como bloques
visuales separados en lugar de un único panel, y los 3 botones del footer aparecen recortados. Además
la altura del calendario está fijada a `$(window).height() * 0.73`, lo que corta contenido visible
antes de que haga falta scroll. Esto degrada la experiencia de uso del calendario de agenda.

## What Changes

- Unificar visualmente el header de navegación (`ul.nav` con flechas y `#dia_actual`), `#calendar` y
  el footer de botones de FullCalendar en un solo panel coherente (mismo fondo/borde/sombra).
- Corregir el recorte de los 3 botones del footer (`ButtonMonth`/`ButtonWeek`/`ButtonDay`) para que
  se vean completos.
- Reemplazar el alto fijo (`$(window).height() * 0.73`) de la configuración de `FullCalendar.Calendar`
  por un cálculo que aproveche el alto máximo disponible de la pantalla, con scroll interno solo
  cuando el contenido realmente lo requiera.

## Capabilities

### New Capabilities
- `agendaEventoTickets/panel-unificado-calendario`: unificación visual del header de navegación +
  calendario + footer de botones en un único panel, y ajuste del alto del calendario al espacio
  disponible de la pantalla.

### Modified Capabilities
(ninguna)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421186-agendaEventoTickets/form.html` (contenedor `#contenedorCalendarioTickets`,
    `ul.nav`, `#calendar`) -- de solo lectura, se regenera con `compilar_y_previsualizar`; el ajuste de
    layout se hace vía las propiedades de los controles existentes (no requiere `crear_control` salvo
    que se decida envolver los elementos en un contenedor nuevo).
  - `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`, función
    `iniciarAgendaEventoTickets()` -- edición directa del `.js` (evento ya existente), config de
    `FullCalendar.Calendar` (`footer`, `height`).
- **Tools MCP para el cambio estructural**: ninguna prevista salvo que durante la implementación se
  determine necesario envolver header+calendario+footer en un contenedor nuevo, en cuyo caso
  correspondería `crear_control` para ese contenedor y `modificar_control`/ajuste de clases
  `RESPONSIVE` sobre los existentes. Siempre seguido de `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna (no se agrega webservice/browser/reporte).
