**Tarea JKmate:** #6316 -- Overlay "caballo" de carga en grillas: posicionarlo sobre el row padre y mantenerlo centrado al scrollear

## Why

El overlay "caballo" que `mostrarSpinnerCarga`/`ocultarSpinnerCarga` muestran sobre una grilla en
carga queda hoy acotado al wrapper de scroll de la tabla (`.dataTables_scroll`) en vez de cubrir
todo el bloque de la grilla (header + body), y el ícono no se mantiene centrado respecto al
viewport visible cuando el usuario scrollea horizontalmente -- se desplaza junto con el contenido
en vez de quedarse fijo en el medio. Surgió al implementar `ba-fix-grid-loading-scroll-zindex` (que
declaró explícitamente este problema fuera de su alcance), y hoy degrada la percepción de carga en
todos los formularios de "Portal de Tickets" que muestran el loader "caballo" sobre una grilla.

## What Changes

- `resolverContenedorGrilla` deja de resolver al primer `.row` ancestro de `.dataTables_scroll`
  (que en la práctica es el mismo `.row` de scroll body, visualmente equivalente a no subir nada) y
  en su lugar resuelve al `.dataTables_wrapper` completo (header + body con scroll + paginación),
  para que el overlay cubra el bloque entero de la grilla.
- El overlay "caballo" (`.spinner-carga-overlay` dentro de un contenedor de grilla) deja de
  centrarse respecto al ancho total scrolleable del contenedor y pasa a mantenerse centrado
  respecto al viewport visible (`.dataTables_scrollBody`/`.dataTables_scroll`) en reposo y mientras
  el usuario scrollea horizontalmente.
- Sin cambios en el bloqueo/desbloqueo de scroll ni en el z-index del header de grilla (ya resueltos
  por `ba-fix-grid-loading-scroll-zindex`).
- **Ampliación de alcance (detectada durante la implementación):** el overlay compartido (ambas
  variantes, puntos y "caballo") hereda `z-index:100000` del markup original de `#spinner`/
  `#spinner-grilla`, muy por encima del z-index de un modal de Bootstrap (~1050) o su backdrop
  (~1040) -- si un modal está abierto sobre el mismo formulario y se dispara el overlay sobre un
  componente detrás de él, queda dibujado por encima del modal. Se baja el z-index del overlay para
  que quede siempre por debajo de `.modal`/`.modal-backdrop`.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `portal_de_tickets/componente-loading-reutilizable`: la variante "caballo" del overlay sobre
  grillas pasa a cubrir el `.dataTables_wrapper` completo (no solo el área de scroll) y a mantener
  el ícono centrado respecto al viewport visible durante el scroll horizontal.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (función
  `resolverContenedorGrilla`) y `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (reglas
  `.spinner-carga-overlay`, `.spinner-carga-grilla-altura-minima`, z-index del overlay). Son
  archivos planos de una Plantilla compartida (no un `form.json`/`form.html` generado), se editan
  directo. El fix de z-index afecta a **cualquier** uso del overlay compartido (variante puntos y
  "caballo"), no solo grillas -- mismo archivo, sin impacto adicional en otros objetos.
- **Tools MCP**: ninguna -- no hay cambio de estructura de control/columna/evento de ningún
  formulario, solo JS/CSS de la Plantilla compartida.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna.
- **Formularios que consumen la Plantilla "Portal de Tickets" y muestran el overlay "caballo"
  sobre una grilla** (se benefician del fix sin requerir cambios propios): `dashboardTicketsInterno`,
  `dashboardTicketsCliente`, `misTicketsInterno`, `misTickets`, `detalle_ticket_interno`,
  `agendaEventoTickets`, entre otros que usan grillas con `mostrarSpinnerCarga`.
