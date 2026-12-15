**Tarea JKmate:** #6486 -- misTareas: hover pinta bordes de azul fijo + click en descanso abre detalle

## Why

En el tablero kanban de `abm/misTareas` (carpeta montada `170421183-misTareas`), el hover sobre
una tarjeta de tarea pinta el borde de un azul fijo en vez de mantener el color propio de la
tarea, y el click sobre una tarjeta de tipo "descanso" abre por error el detalle de tarea (un
descanso no es una tarea real, no tiene nada que ver/editar). Ambos son defectos de UX reportados
por el desarrollador responsable del formulario.

## What Changes

- El hover sobre una tarjeta del tablero (`.kanban-card > .card-body:hover` en el CSS del HTMLBOX
  `CONTROL_FORM_17042365`) deja de forzar `border: 3px solid #7A9EEB !important` y en su lugar
  pinta el borde completo (4 lados) con el color propio de esa tarea, vía la variable CSS
  `--color-card` (nueva, seteada por `construirTarea()` en `FORM_SCRIPTS.js` junto al
  `border-left: 3px solid ${color}` existente) -- mantiene el mismo efecto visual de "borde
  completo al pasar el mouse" que ya existía, solo cambia el color fijo por el de la tarea.
- El handler global `$(document).on('click', '.kanban-card', ...)` en `FORM_ONLOAD.js` deja de
  llamar a `verDetalleTarea()` cuando la tarjeta clickeada corresponde a una tarea de tipo
  descanso (`ES_DESCANSO === 1`) **no compartido**, y sigue llamándola sin cambios para tareas
  normales y para descansos **compartidos** por varios desarrolladores (ahí el detalle es la forma
  en que un admin ve qué desarrollador puntual está en ese descanso, feature ya cubierta por
  `ba-fix-tarjetas-descanso-compartido-mis-tareas` -- conflicto detectado al implementar este
  change, ver tasks.md 2.1).

## Capabilities

### New Capabilities

- `misTareas/hover-color-card-tablero`: al pasar el mouse sobre una card del tablero kanban, el
  borde conserva el color propio de esa tarea (prioridad, o gris para descanso activo) en vez de
  forzar un azul fijo.
- `misTareas/click-card-descanso-sin-detalle`: el click sobre una card de tablero cuya tarea es un
  descanso (`ES_DESCANSO`) **no compartido** no dispara la apertura del detalle de tarea; el click
  sobre una card de tarea normal, o sobre una card de descanso **compartido** por varios
  desarrolladores, sigue abriéndolo sin cambios.

### Modified Capabilities

Ninguna -- no hay specs existentes que documenten hoy el comportamiento de hover o de click sobre
una card del tablero (la búsqueda en `openspec list --specs` solo encontró specs sobre
presentación/identificador de card y sobre el listado de archivados, no sobre el tablero kanban en
sí), por lo que ambos comportamientos corregidos se documentan como capabilities nuevas.

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_ONLOAD.js` (líneas 70-73): handler
    de click `.kanban-card`, evento ya existente -- se edita directo el `.js`.
  - `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js` (`construirTarea()`):
    agrega la variable CSS `--color-card` al `style` inline del `.card-body`, evento ya existente --
    se edita directo el `.js`.
  - CSS del control `CONTROL_FORM_17042365` (HTMLBOX "Administrador de tareas" / tablero), regla
    `.kanban-card > .card-body:hover` dentro de su propiedad `TEXTO` (ver `form.json`).
- **Tools MCP para el cambio estructural**: `modificar_control` sobre `CONTROL_FORM_17042365`
  para actualizar el bloque `<style>` embebido en su `TEXTO` (no es un control nuevo, es
  modificación de propiedad de un control existente). Edición directa del `.js` de los eventos
  `CLICK` del documento (`FORM_ONLOAD.js`) y `FORM_SCRIPTS.js` (ambos de ámbito formulario, ya
  existentes). Después de cada tanda de cambios, correr `compilar_y_previsualizar` y verificar en
  `form.html`/`form.json` frescos.
- **Cambios de BD**: sin cambios de esquema -- ninguna tarea de este change toca tablas,
  procedures, vistas, triggers ni índices.
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo.
