**Tarea JKmate:** #6161 -- Formulario Mis Tareas: cambiar filtros de panel colapsable a popover

## Why

En el formulario "Mis Tareas" (`170421183-misTareas`), el panel de filtros (`COLLAPSE_FILTROS`) se
abre hoy como un collapse de Bootstrap que empuja el tablero kanban hacia abajo al expandirse. Esto
degrada la experiencia de uso: el usuario pierde de vista el tablero cada vez que necesita ajustar un
filtro. Se pide convertir ese mismo bloque en un panel flotante (popover) anclado al botón "Filtros",
que se superponga al contenido sin desplazar el layout.

## What Changes

- El botón `BTN_FILTROS` deja de hacer `$('#COLLAPSE_FILTROS').collapse('toggle')` y pasa a mostrar/
  ocultar `COLLAPSE_FILTROS` como panel flotante (popover) posicionado y anclado al propio botón,
  superpuesto sobre el tablero kanban en vez de empujarlo.
- El panel se cierra al: volver a hacer click en `BTN_FILTROS`, hacer click fuera del panel, o
  presionar `BTN_BUSCAR_FILTROS` (comportamiento de cierre al buscar ya existente, se preserva).
- Se ajusta el ancho del panel a un valor fijo razonable (350-450px) con scroll interno si hace falta,
  para mantener la legibilidad de los campos fuera del flujo normal del documento.
- Comportamiento responsive: el popover debe verse y posicionarse correctamente tanto en desktop como
  en pantallas angostas.
- Ningún campo de filtro, dataset de combo, ni la lógica de `BTN_BUSCAR_FILTROS_CLICK` /
  `BTN_LIMPIAR_FILTROS_CLICK` cambia — es un cambio puramente de presentación/interacción del
  contenedor.

## Capabilities

### New Capabilities
- `misTareas/filtros-panel-flotante`: el panel de filtros de "Mis Tareas" se comporta como un popover
  flotante anclado al botón "Filtros" (posicionamiento, apertura/cierre, no desplazamiento del
  tablero), en lugar de un collapse inline.

### Modified Capabilities
(ninguna — `misTareas/filtro-desarrollador-admin` regula qué campos/lógica tiene el panel y la
visibilidad de `BTN_FILTROS` según `_usuario.ES_ADMIN`; ninguno de esos requisitos cambia con este
change, solo el mecanismo visual de apertura del contenedor.)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/` (`abm/misTareas`).
- **Control existente**: `COLLAPSE_FILTROS` (`COD_TIPO_CONTROL` 201, PANEL COLLAPSE) — no se elimina
  ni se recrea; se reestiliza/reposiciona vía CSS y se cambia la lógica JS que lo abre/cierra. No hace
  falta ninguna tool MCP de creación de control nuevo; si se necesita ajustar `RESPONSIVE` o alguna
  propiedad del control existente, se usa `modificar_control`.
- **Evento a modificar**: `BTN_FILTROS_CLICK` (evento de control ya existente) — se edita directamente
  el `.js` en `eventos/` de ese formulario, ya que es un evento existente (no requiere
  `crear_evento_control`).
- **Posible JS adicional**: manejo de click-afuera para cerrar el popover, probablemente agregado en
  el mismo evento `BTN_FILTROS_CLICK` o en `onLoad` del formulario si se necesita un listener global
  — a definir en design.md.
- **Base de datos**: sin cambios de esquema (sin DDL ni INSERT).
- **Dependencias**: sin nuevas dependencias de webservice/browser/reporte a declarar en
  `dependencias/dependencias.json`.
