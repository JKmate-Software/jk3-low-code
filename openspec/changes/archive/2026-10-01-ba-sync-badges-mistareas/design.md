## Context

Ver `proposal.md` - Why. La lógica de comparación (`codDesarrolladorFiltro` vs `codDesarrollador`)
se necesita en tres puntos distintos del formulario `abm/misTareas`: los dos handlers de click de
badge en `170421183-FORM_ONLOAD.js` (líneas 144-160), el handler del botón "Buscar"
(`170421183-170422529-BTN_BUSCAR_FILTROS_CLICK.js`) y el bloque de restauración de filtros desde URL
en `170421183-FORM_ONLOAD.js` (líneas 118-140). Todos son eventos ya existentes; se editan
directamente sus `.js` en `eventos/`, sin `crear_evento_*`.

## Goals / Non-Goals

**Goals:**
- Un único punto de verdad para decidir qué badge queda visualmente activo dado un
  `codDesarrolladorFiltro`, reutilizado desde los tres call sites.
- Reusar el patrón visual ya validado en `abm/misTickets` (clase `badge-activo` agregada/quitada
  por jQuery).

**Non-Goals:**
- No migrar `misTareas` al mecanismo `filtrosActivos`/`plantilla.js` de `abm/misTickets`.
- No cambiar el comportamiento de filtrado (qué desarrollador queda seleccionado, qué trae la
  grilla).

## Decisions

- **Función centralizada en `SCRIPT`**: agregar una función camelCase (p.ej.
  `actualizarBadgesFiltroDesarrollador(codFiltro)`) en el bloque `SCRIPT` de `abm/misTareas`
  (declarada una sola vez, invocada desde los tres eventos), en línea con la convención de que los
  eventos solo llaman funciones sin lógica extensa inline. Alternativa descartada: duplicar el
  `if/else` de comparación en cada uno de los tres `.js` - mayor riesgo de que los tres puntos
  diverjan a futuro.
- La función recibe `codFiltro` (el valor ya resuelto de `codDesarrolladorFiltro` en cada call
  site, incluyendo `undefined`) y aplica tres casos:
  - `codFiltro === codDesarrollador` → activa `CONTROL_FORM_17042398`, desactiva
    `CONTROL_FORM_17042400`.
  - `codFiltro === undefined` → activa `CONTROL_FORM_17042400`, desactiva
    `CONTROL_FORM_17042398`.
  - cualquier otro valor → desactiva ambos.
- **Manipulación del DOM vía jQuery** (`$('#CONTROL_FORM_17042398').addClass/removeClass(...)`),
  nunca `document.getElementById`/`querySelector`, siguiendo la convención de estilo del IDE JK3.
- **Clase visual**: reusar el nombre `badge-activo` de `abm/misTickets` para consistencia visual
  entre formularios. Si esa clase no existe ya en los estilos propios de `abm/misTareas` (a
  diferencia de `misTickets`, que la trae de `Plantillas/Portal de Tickets/plantilla.js`), agregarla
  con la tool MCP `modificar_control` (o el mecanismo de estilos que use el formulario) en vez de
  editar `form.html` a mano - a confirmar durante la implementación, revisando primero si
  `abm/misTareas` ya tiene esa clase disponible.
- Los click handlers de los badges (que ya fijan `codDesarrolladorFiltro` y disparan la recarga del
  tablero) llaman a la función centralizada con el nuevo valor ya calculado, en vez de asumir
  directamente "activo/inactivo" por ser el badge clickeado - así los tres call sites comparten
  exactamente la misma regla de negocio.

## Risks / Trade-offs

- [La clase `badge-activo` podría no estar disponible en el CSS propio de `abm/misTareas` (solo
  existe hoy en la plantilla de `misTickets`)] → Mitigación: verificar durante la implementación
  (`obtener_estado_formulario`/inspección de `form.html`) antes de asumir que alcanza con
  agregar/quitar la clase; si falta, agregarla vía tooling MCP, no a mano.
- [Un cuarto call site futuro que fije `codDesarrolladorFiltro` sin pasar por la función
  centralizada quedaría con los badges desincronizados] → Mitigación: la función queda declarada en
  `SCRIPT` como el único lugar donde vive esta regla; cualquier código nuevo que toque el filtro de
  desarrollador debe llamarla.
