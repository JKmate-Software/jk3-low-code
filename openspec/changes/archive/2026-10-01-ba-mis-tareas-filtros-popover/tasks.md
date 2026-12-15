## 1. Estilos del panel flotante

- [x] 1.1 Agregar la clase CSS dedicada (ej. `.filtros-popover`) con `position: absolute`, ancho fijo
  entre 350px y 450px, `z-index` por encima del tablero kanban, y `overflow-y: auto`/`max-height`
  para scroll interno cuando el contenido excede la altura disponible (design.md - Decisión 3.1).
  Aplicarla vía `modificar_control` sobre `COLLAPSE_FILTROS` (propiedad de clases del control, nunca
  `style=` inline), y verificar con `compilar_y_previsualizar` + lectura en frío de `form.json`/
  `form.html` que la clase quedó asignada al control.
- [x] 1.2 Verificar visualmente (Claude in Chrome o navegador) que, con la clase aplicada pero el
  toggle todavía sin cambiar (control 1.3), el panel al abrirse se posiciona anclado a `BTN_FILTROS`
  y no desplaza el tablero kanban.

## 2. Apertura/cierre como popover

- [x] 2.1 Editar el `.js` existente del evento `BTN_FILTROS_CLICK` (en `eventos/` del formulario
  `170421183-misTareas`) para reemplazar `$('#COLLAPSE_FILTROS').collapse('toggle')` por el toggle de
  visibilidad del panel flotante (mostrar/ocultar con jQuery, ej. `.toggle()`/clases de visibilidad),
  siguiendo design.md - Decisión 1. Si la lógica crece, extraerla a una función camelCase en `SCRIPT`
  (ej. `toggleFiltrosPopover()`) invocada desde el evento (design.md - Decisión 3).
- [x] 2.2 Agregar el listener de click-afuera namespaceado (`click.filtrosPopover` en `document`,
  design.md - Decisión 2) que oculta el panel cuando el click ocurre fuera de `#COLLAPSE_FILTROS` y
  fuera de `#BTN_FILTROS`; agregarlo al abrir el panel y removerlo (`off('click.filtrosPopover')`) al
  cerrarlo, para no acumular handlers globales.
- [x] 2.3 Editar el `.js` existente del evento `BTN_BUSCAR_FILTROS_CLICK` para ocultar el panel al
  final del evento, después de la lógica de búsqueda actual, sin modificar esa lógica (design.md -
  Decisión 4).
- [x] 2.4 Correr `compilar_y_previsualizar` tras 2.1-2.3 y confirmar `exitoso: true` antes de seguir.

## 3. Verificación funcional

- [x] 3.1 Verificación manual (con captura o descripción explícita confirmada por el desarrollador):
  click en "Filtros" abre el panel flotante sin desplazar el tablero kanban; click de nuevo en
  "Filtros" lo cierra; click afuera del panel lo cierra; los campos de filtro (prioridad,
  desarrollador responsable, desarrollador, estado, tipo, empresa, fecha desde, fecha hasta, código
  de tarea) siguen visibles y funcionando dentro del popover.
- [x] 3.2 Verificación manual en resolución angosta (mobile/tablet): el panel se muestra completo
  dentro del viewport, sin quedar cortado, y sigue sin desplazar el tablero kanban.
- [x] 3.3 Verificar que `BTN_BUSCAR_FILTROS` sigue recargando el tablero con los filtros aplicados
  (mismo comportamiento de `BTN_BUSCAR_FILTROS_CLICK` que antes del cambio) y que además cierra el
  panel; y que `BTN_LIMPIAR_FILTROS_CLICK` sigue funcionando sin cambios.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Agregar/actualizar `playwright/specs/misTareas.spec.js` (o el spec existente del
  formulario, si ya hay uno) con un caso que abra "Mis Tareas", haga click en `BTN_FILTROS`, y
  verifique que el panel de filtros queda visible como overlay y que la posición del tablero kanban
  (ej. bounding box de un elemento de referencia del tablero) no cambia entre antes/después de abrir
  el panel.
- [x] 4.2 Agregar un caso que verifique el cierre del panel por los tres caminos: click de nuevo en
  `BTN_FILTROS`, click fuera del panel, y click en `BTN_BUSCAR_FILTROS`.
