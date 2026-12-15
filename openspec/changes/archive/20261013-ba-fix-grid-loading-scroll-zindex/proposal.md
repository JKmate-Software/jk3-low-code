**Tarea JKmate:** #6312 -- Grilla: permitir scroll durante loading (caballo) y quitar z-index especial en thead

## Why

El overlay "caballo" que se muestra sobre una grilla mientras carga datos bloquea hoy el scroll
(vertical y horizontal) de esa grilla, tanto por CSS (`overflow-x:hidden` vía la clase
`.spinner-carga-bloqueando-scroll`) como por un guard en el handler de drag manual de
`plantilla.js`. Este bloqueo ya no corresponde: el desarrollador pidió que el usuario pueda seguir
scrolleando la grilla con normalidad mientras el overlay/caballo está visible. Además queda un
bloque CSS (`.dataTables_scrollHead, .datagrid thead { z-index: 100001; }`) agregado para un
problema de apilamiento que ya no aplica y debe eliminarse.

## What Changes

- Quitar el bloqueo de scroll de grillas durante la carga: eliminar la regla CSS
  `.spinner-carga-bloqueando-scroll` (`plantilla.css`) y los `addClass`/`removeClass` de esa clase en
  `mostrarSpinnerCarga`/`ocultarSpinnerCarga` (`plantilla.js`), y eliminar el guard del handler
  `mousedown` de `.dataTables_wrapper` que aborta el drag manual cuando esa clase está presente.
- Eliminar el bloque CSS `.dataTables_scrollHead, .datagrid thead { position: relative; z-index:
  100001; }` de `plantilla.css`.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `portal_de_tickets/componente-loading-reutilizable`: el overlay de carga sobre grillas (variante
  "caballo") deja de bloquear el scroll/drag de la grilla mientras está visible, y se elimina el
  z-index especial que fijaba el header de la grilla por encima de ese overlay.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` y
  `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` -- plantilla compartida (`COD_PLANTILLA_JK3 =
  170424`) usada por todos los formularios que muestran el overlay "caballo" sobre una grilla
  (`dashboardTicketsInterno`, `dashboardTicketsCliente`, `misTicketsInterno`, `misTickets`,
  `detalleTicketInterno`, `agendaEventoTickets`, entre otros). El cambio es puramente en la
  plantilla compartida -- no requiere tocar el JS de evento de ningún formulario individual.
- **Tools MCP**: ninguna (no es cambio estructural de un formulario -- `plantilla.css`/`plantilla.js`
  se editan directamente como archivo, no vía `crear_control`/`modificar_control`).
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias**: sin dependencias nuevas a declarar en `dependencias.json`.
