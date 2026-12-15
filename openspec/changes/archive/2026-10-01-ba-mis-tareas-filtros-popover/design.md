## Context

`COLLAPSE_FILTROS` es un control `PANEL COLLAPSE` (`COD_TIPO_CONTROL` 201) real del formulario
`170421183-misTareas`, con `RESPONSIVE: col-md-12 collapse-borde`, que contiene los controles de
filtro ya existentes (selects `SELECT AJAX`, inputs de fecha `INPUT DATE2`, texto). Hoy
`BTN_FILTROS_CLICK` solo ejecuta `$('#COLLAPSE_FILTROS').collapse('toggle')`, usando el
comportamiento nativo de collapse de Bootstrap (ya cargado en el proyecto, sin agregar dependencias
nuevas — ver `jk3-javascript-conventions`, prohibido CDN externo).

Ver `proposal.md` - Why / What Changes para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Definir el mecanismo concreto de posicionamiento/apertura/cierre del panel sin migrar sus
  controles internos a otro contenedor.
- Dejar explícito dónde vive el nuevo JS (mismo evento existente vs. función nueva en `SCRIPT`) para
  que `tasks.md` pueda desglosarlo en pasos concretos.

**Non-Goals:**
- No se define aquí ningún cambio de campos de filtro, datasets ni lógica de búsqueda (cubierto por
  specs ya existentes, sin cambios).
- No se evalúa reemplazar `COLLAPSE_FILTROS` por un tipo de control distinto — no existe alternativa
  nativa en el catálogo JK3 (confirmado en la tarea de origen).

## Decisions

**Decisión 1 — Reposicionar el mismo elemento `COLLAPSE_FILTROS` en vez de usar el popover nativo de
Bootstrap (`.popover()`).**
El popover nativo de Bootstrap clona/inyecta el contenido HTML dentro de un contenedor generado
dinámicamente (`.popover-body`), lo que rompe el binding de los controles internos (`SELECT AJAX`,
`INPUT DATE2`, etc. dependen de sus IDs y de los bindings jQuery que JK3 aplica sobre el DOM original
del formulario). En cambio, se mantiene `COLLAPSE_FILTROS` como el mismo elemento del DOM, y se
cambia su comportamiento visual con CSS (`position: absolute`, `z-index`, ancho fijo) + toggle por
JS, replicando el patrón visual de un `dropdown-menu` de Bootstrap pero sin mover los controles de
lugar. Alternativa descartada: usar `.popover()` nativo con `html: true` y el HTML del panel como
contenido — descartada por el riesgo de bindings rotos.

**Decisión 2 — Cierre por click-afuera con listener en `document`, scopeado por clase/ID del panel.**
Se agrega un handler jQuery en `document` (`$(document).on('click', ...)`) que verifica si el click
ocurrió fuera de `#COLLAPSE_FILTROS` y fuera de `#BTN_FILTROS`, y en ese caso oculta el panel. Este
listener solo tiene sentido mientras el panel está abierto, así que se agrega al abrir el panel y se
remueve (namespaced, ej. `click.filtrosPopover`) al cerrarlo, para no acumular handlers globales cada
vez que se abre/cierra el panel a lo largo de la sesión del formulario.

**Decisión 3 — El código va en el evento existente `BTN_FILTROS_CLICK`, sin crear evento nuevo.**
Como el disparador sigue siendo el mismo botón y el mismo evento, no aplica `crear_evento_control` —
se edita directamente el `.js` ya existente en `eventos/` (regla del repo para eventos ya creados).
Si la lógica de mostrar/ocultar y el listener de click-afuera resultan extensos, se extraen a una
función camelCase declarada en `SCRIPT` (ej. `toggleFiltrosPopover()`), y `BTN_FILTROS_CLICK` solo la
invoca — siguiendo la convención de mantener los eventos sin lógica extensa inline.

**Decisión 3.1 — El ancho fijo del popover es una excepción consciente a la regla de layout del
repo, implementada como clase CSS dedicada (nunca `style=` inline).**
`CLAUDE.md` fija que los anchos de control se controlan exclusivamente vía `RESPONSIVE` con clases
Bootstrap (`col-md-4`, etc.), nunca con estilos en línea ni anchos fijos — esa regla rige el grid de
columnas dentro del flujo normal del formulario. `COLLAPSE_FILTROS` deja de participar de ese flujo
al convertirse en panel flotante (`position: absolute`, fuera del grid), y la propia tarea de origen
pide explícitamente un ancho fijo razonable (350-450px) para ese panel superpuesto — no hay ninguna
clase `col-md-*` que exprese "ancho fijo en píxeles de un panel flotante anclado". Para no violar la
letra de la regla (nunca `style=` inline) mientras se cumple el pedido, el ancho/posicionamiento se
define en una clase CSS propia del formulario (ej. `.filtros-popover`) aplicada al control vía su
propiedad de clases existente, no vía atributo `style` inline.

**Decisión 4 — Cierre al buscar se resuelve agregando la ocultación del panel dentro de
`BTN_BUSCAR_FILTROS_CLICK` (evento existente), sin tocar su lógica de filtrado.**
Se agrega una línea que oculta `COLLAPSE_FILTROS` al final de ese evento existente, después de la
lógica de búsqueda actual, sin modificarla.

## Risks / Trade-offs

- [Riesgo] El posicionamiento `position: absolute` anclado a `BTN_FILTROS` puede desalinearse en
  layouts donde el formulario tiene scroll horizontal o contenedores con `overflow: hidden` que
  recorten el panel flotante → Mitigación: probar visualmente en desktop y en una resolución angosta
  (criterio de aceptación de la tarea) antes de dar el cambio por terminado; si algún contenedor
  padre tiene `overflow: hidden`, ajustar el `z-index`/contexto de apilamiento en vez de tocar la
  estructura del formulario.
- [Riesgo] El listener global de click-afuera en `document` podría interferir con otros handlers de
  click del formulario si no se namespacea correctamente → Mitigación: usar un namespace de evento
  jQuery dedicado (`click.filtrosPopover`) y removerlo explícitamente al cerrar el panel (Decisión 2).
