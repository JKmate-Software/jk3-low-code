**Tarea JKmate:** #6132 -- Corregir altura dinamica de paneles "Actividad reciente" y "Pendientes por responsable" en dashboard de tickets interno

## Why

En `dashboardTicketsInterno`, el panel "Actividad reciente" (`CONTROL_FORM_17042128`) tiene la
clase `h-100`, lo que lo obliga a estirarse a la altura de fila de Bootstrap (misma altura que su
panel hermano `Pendientes por responsable`, `CONTROL_FORM_17042129`) en vez de ocupar solo el alto
que necesita su propio contenido. Cuando tiene poca actividad, queda un espacio en blanco grande al
final del panel. El comportamiento deseado es el inverso: "Actividad reciente" debe ser la
referencia de altura natural, y "Pendientes por responsable" debe adaptarse a ella.

## What Changes

- Quitar la clase `h-100` (o cualquier otra que fuerce el estirado por fila) de la card contenedora
  del panel "Actividad reciente" (`CONTROL_FORM_17042128`), para que su altura dependa únicamente
  de su propio contenido renderizado.
- Reemplazar el `max-height:21rem` fijo en línea del div `#pendientes-responsable-lista` (dentro de
  `CONTROL_FORM_17042134`) por una sincronización dinámica: leer en JS la altura final renderizada
  de la card de "Actividad reciente" y aplicarla como altura al contenedor/listado de "Pendientes
  por responsable", con `overflow-y: auto` únicamente cuando el contenido excede esa altura.
- Disparar (o re-disparar) esa sincronización después de que ambos paneles ya tienen datos
  pintados (tras `cargarActividadReciente`/`pendientesPorResponsable` en
  `170421174-FORM_SCRIPTS.js`), y ante resize de ventana en desktop, para que la altura calculada
  no quede desactualizada.

## Capabilities

### New Capabilities
- `dashboardTicketsInterno/sincronizacion-altura-paneles`: sincronización dinámica de la altura
  entre los paneles "Actividad reciente" y "Pendientes por responsable" del dashboard interno de
  tickets.

### Modified Capabilities
(ninguna -- no existe capability previa que documente el comportamiento de altura de estos
paneles; `dashboardTicketsInterno/alertas-operativas-reales`, `.../novedades-audiencia-administrador`
y `.../remocion-proximas-acciones` cubren otras secciones del mismo dashboard y no se ven afectadas)

## Impact

- **Formulario/código afectado**: `JK3-ADA/Forms/170421174-dashboardTicketsInterno/`
  - Control `CONTROL_FORM_17042128` (panel "Actividad reciente", card con clase `h-100` a
    remover/ajustar).
  - Control `CONTROL_FORM_17042134` (HTMLBOX interno de "Pendientes por responsable", contiene el
    `style="max-height:21rem;overflow:auto;"` en línea sobre `#pendientes-responsable-lista` a
    reemplazar por lógica dinámica).
  - `eventos/170421174-FORM_SCRIPTS.js`: funciones `cargarActividadReciente` y
    `pendientesPorResponsable` -- se agrega la función de sincronización de altura, invocada luego
    de que ambas terminan de pintar.
  - `eventos/170421174-FORM_ONLOAD.js`: solo si hace falta enganchar el resize de ventana ahí.
- **Tools MCP para el cambio estructural**: `modificar_control` (para ajustar `CLASE`/`TEXTO` de
  `CONTROL_FORM_17042128` y `CONTROL_FORM_17042134`); el JS de sincronización va directo en el
  `.js` de evento ya existente (edición directa, no requiere `crear_evento_*`).
- **Cambios de BD**: sin cambios de esquema -- no hay DDL ni objetos de base involucrados.
- **Dependencias nuevas**: ninguna -- no se agrega webservice/browser/reporte.
