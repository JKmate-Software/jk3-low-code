**Tarea JKmate:** #6175 -- misTareas: sincronizar estado visual de badges Mis tareas/Todo el equipo con el filtro activo

## Why

En el panel de filtros (admin-only) de `abm/misTareas`, los badges "Mis tareas" / "Todo el equipo"
y el select "Desarrollador" filtran las tareas correctamente, pero ninguno de los tres controles
refleja visualmente cuál filtro está activo. El usuario admin pierde la referencia de qué vista está
viendo, a diferencia de `abm/misTickets`, que ya resuelve este mismo problema con un patrón de badge
activo/inactivo.

## What Changes

- Al clickear el badge "Mis tareas" (`CONTROL_FORM_17042398`), marcarlo visualmente activo y
  desmarcar "Todo el equipo" (`CONTROL_FORM_17042400`).
- Al clickear el badge "Todo el equipo", marcarlo visualmente activo y desmarcar "Mis tareas".
- Al aplicar el filtro con el botón "Buscar" del panel (usando el select "Desarrollador",
  `CONTROL_FORM_17042370`), sincronizar el estado visual de ambos badges según el desarrollador
  filtrado quede igual al usuario logueado, quede vacío, o sea un tercero.
- Reflejar el mismo estado correcto al cargar el formulario, incluyendo cuando el filtro de
  desarrollador viene restaurado desde la URL.
- No se introduce ningún capability nuevo: es una extensión visual del mecanismo de filtrado por
  desarrollador ya cubierto por `misTareas/filtro-desarrollador-admin`.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/filtro-desarrollador-admin`: agrega el requerimiento de sincronizar el estado visual
  (clase de badge activo) de `CONTROL_FORM_17042398` y `CONTROL_FORM_17042400` con el filtro de
  desarrollador efectivamente aplicado (click en badge, aplicación vía "Buscar", o restauración
  desde URL al cargar el formulario). No cambia qué desarrollador queda filtrado ni qué datos trae
  la grilla, solo el estado visual de los badges.

## Impact

- **Código/formulario afectado**: `abm/misTareas` (`COD_PROCESO_SISTEMA` 170421183):
  - `170421183-FORM_ONLOAD.js` -- handlers de click de los badges (líneas 144-160) y bloque de
    restauración de filtros desde URL (líneas 118-140). Son eventos ya existentes, se editan
    directamente los `.js` en `eventos/`.
  - `170421183-170422529-BTN_BUSCAR_FILTROS_CLICK.js` -- aplicación del filtro vía botón "Buscar".
    Evento ya existente, se edita directamente.
- **Tools MCP para cambio estructural**: no se prevé ninguna (no se agregan/quitan controles). Si
  hiciera falta una clase CSS nueva en `form.html` para el estado "activo" (replicando `.badge-activo`
  de `abm/misTickets`), se agrega con las tools MCP correspondientes (`modificar_control`), nunca
  editando `form.html` a mano. Después de cualquier cambio estructural, correr
  `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna -- no se linkea ningún webservice/browser/reporte nuevo.
- **Referencia de patrón visual**: `JK3-ADA/Forms/170421172-misTickets` (clases `.badge-filtro` /
  `.badge-activo`, handler delegado en `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js:673-700`).
