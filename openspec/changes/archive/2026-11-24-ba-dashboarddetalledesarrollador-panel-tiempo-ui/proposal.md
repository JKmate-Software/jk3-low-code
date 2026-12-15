**Tarea JKmate:** #6908 -- Ajustes de UI en panel "En que se fue el tiempo" de dashboardDetallexDesarrollador

## Why

El panel "En que se fue el tiempo" del formulario `abm/dashboardDetallexDesarrollador` muestra un
div decorativo sin información relevante, el contenido no tiene padding y el listado de tipos de
tarea no tiene ninguna marca visual por ítem, dificultando la lectura rápida del desglose de
tiempo.

## What Changes

- Ocultar el primer div con clase `d-flex rounded-3 overflow-hidden mb-3` dentro del panel "En que
  se fue el tiempo" (no aporta información relevante).
- Agregar la clase `p-3` al control `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` para que el contenido tenga
  padding.
- Agregar un dot (punto) a la izquierda del nombre del tipo de tarea en cada `<li class="py-1">`
  del listado.

## Capabilities

### New Capabilities
- `dashboard_detallex_desarrollador/panel-tiempo-ui`: presentación visual del panel "En que se fue
  el tiempo" (visibilidad del div decorativo, padding del contenedor, marca visual por ítem del
  listado de tipos de tarea).

### Modified Capabilities
(ninguna -- no existe spec previo para este formulario)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/` --
  control `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` del panel "En que se fue el tiempo" (markup HTML/CSS
  dentro del htmlbox; posible ajuste del evento que renderiza el listado para agregar el dot por
  ítem).
- **Tools MCP para el cambio estructural**: `modificar_control` (clase `p-3` del htmlbox) y,
  según cómo esté generado el markup del listado, edición directa del `.js` de un evento ya
  existente (dot por `<li>`) -- se confirma al implementar, revisando el `AGENTS.md` del
  formulario.
- **Cambios de BD**: sin cambios de esquema (cambio puramente de UI/layout).
- **Dependencias nuevas**: ninguna -- no se agrega webservice/browser/reporte nuevo.
