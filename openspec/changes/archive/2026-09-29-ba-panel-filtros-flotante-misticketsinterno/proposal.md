**Tarea JKmate:** #6179 -- Panel de filtros flotante en misTicketsInterno (formato misTareas, anclado a la derecha)

## Why

En el formulario "Mis Tickets Interno" (`170421179-misTicketsInterno`), el panel de filtros
(control `PANEL COLLAPSE`, referenciado como `#CONTROL_FORM_17042357`) se abre hoy como un collapse
de Bootstrap (`.collapse('toggle')`) disparado desde `BTN_FILTROS`, que empuja el listado hacia abajo
al expandirse. El formulario "Mis Tareas" ya resolvió este mismo problema (change
`ba-mis-tareas-filtros-popover`, capability `misTareas/filtros-panel-flotante`): el panel de filtros
se muestra como panel flotante anclado al botón que lo dispara, sin desplazar el layout. Se pide
replicar ese mismo patrón en `misTicketsInterno`, con una diferencia de anclaje: como `BTN_FILTROS`
está ubicado al fondo a la derecha de la pantalla, el panel debe anclarse al borde derecho del botón
(crece hacia la izquierda), no al izquierdo como en misTareas.

## What Changes

- El botón `BTN_FILTROS` (`COD_PROCESO_SISTEMA_CONTROL` 17042358) deja de hacer
  `$('#CONTROL_FORM_17042357').collapse('toggle')` y pasa a mostrar/ocultar el panel de filtros
  (`PANEL COLLAPSE`, `#CONTROL_FORM_17042357`) como panel flotante posicionado y anclado al propio
  botón, superpuesto sobre el listado en vez de empujarlo.
- El panel se ancla siempre al **borde derecho** de `BTN_FILTROS` (a diferencia de misTareas, que
  ancla a la izquierda), de forma que quede dentro del viewport dado que el botón está al fondo a la
  derecha de la pantalla.
- El panel se cierra al: volver a hacer click en `BTN_FILTROS`, o hacer click fuera del panel
  (mismo comportamiento que misTareas).
- El botón `BTN_LIMPIAR` pasa a estar dentro del panel flotante, agrupado con el resto de los
  controles de filtro (hoy está fuera/separado del panel).
- Ningún campo de filtro (`SELECT_RESPONSABLE`, `SELECT_PRIORIDAD`, `SELECT_CLIENTE`,
  `select_agendado_a`, `INPUT_NRO_TICKET`, fechas, badges), ni su lógica de búsqueda, cambia — es un
  cambio puramente de presentación/interacción del contenedor y de ubicación del botón Limpiar.

## Capabilities

### New Capabilities
- `misTicketsInterno/filtros-panel-flotante`: el panel de filtros de "Mis Tickets Interno" se
  comporta como panel flotante anclado al borde derecho del botón "Filtros" (posicionamiento,
  apertura/cierre, no desplazamiento del listado, ubicación del botón Limpiar dentro del panel), en
  lugar de un collapse inline.

### Modified Capabilities
(ninguna — `misTicketsInterno/filtro-agendado-a-desarrollador` y
`misTicketsInterno/listado-agenda-tickets` regulan contenido/lógica del listado y de los filtros;
ninguno de esos requisitos cambia con este change, solo el mecanismo visual de apertura del
contenedor y la ubicación del botón Limpiar.)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170421179-misTicketsInterno/`.
- **Control existente**: `PANEL COLLAPSE` (`COD_TIPO_CONTROL` 201, `#CONTROL_FORM_17042357`) — no se
  elimina ni se recrea; se reestiliza/reposiciona vía CSS y se cambia la lógica JS que lo abre/cierra.
  Si se necesita ajustar `RESPONSIVE` o alguna propiedad del control existente (incluyendo mover
  `BTN_LIMPIAR` dentro del panel), se usa `modificar_control`/`mover_control` — no `crear_control`.
- **Evento a modificar**: `CONTROL_FORM_17042358_CLICK` (evento existente de `BTN_FILTROS`) — se
  edita directamente el `.js` en `eventos/` de ese formulario. Posible listener de click-afuera
  agregado en el mismo evento o en `onLoad` del formulario, a definir en design.md.
- **Referencia de implementación**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  (funciones `abrirFiltrosPopover`/`cerrarFiltrosPopover`/`toggleFiltrosPopover`) y
  `openspec/changes/ba-mis-tareas-filtros-popover/design.md` (rationale de por qué no se usa
  `.popover()` nativo de Bootstrap: clona el contenido a un `.popover-body` dinámico y rompe
  bindings de SELECT AJAX/INPUT DATE2).
- **Base de datos**: sin cambios de esquema (sin DDL ni INSERT).
- **Dependencias**: sin nuevas dependencias de webservice/browser/reporte a declarar en
  `dependencias/dependencias.json`.
