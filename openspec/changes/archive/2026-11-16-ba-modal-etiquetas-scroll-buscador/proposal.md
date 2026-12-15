**Tarea JKmate:** #6790 -- misTareas - Modal etiquetas: scroll contenido + buscador de filtrado

## Why

En `abm/misTareas`, el modal "Etiquetas" (`#modal-etiquetas`) lista todas las etiquetas personales
del usuario sin límite de alto: cuando hay muchas, el modal completo crece indefinidamente en vez de
scrollear solo el listado, y no hay forma de buscar una etiqueta puntual dentro de esa lista.

## What Changes

- El `.modal-body` de `#modal-etiquetas` pasa a `overflow: hidden`.
- `#CONTENEDOR_ETIQUETAS` pasa a tener `max-height: 50vh` y `overflow-y: auto`, para que el scroll
  quede contenido ahí y no en el modal completo.
- Se agrega, debajo de la línea separadora existente y arriba de `#CONTENEDOR_ETIQUETAS`, un input de
  búsqueda (mismo estilo que los demás buscadores del sistema, con ícono de lupa de fondo) que filtra
  por JS en el cliente las etiquetas visibles dentro de `#CONTENEDOR_ETIQUETAS` a medida que el
  usuario tipea.

No modifica `#modal-select-etiqueta` (picker de asignación de etiquetas a una tarea) ni agrega
filtrado server-side: el filtrado es puramente client-side sobre el listado ya cargado.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/etiquetas-personales-usuario`: agrega contención de scroll y buscador client-side al
  listado de etiquetas del modal "Etiquetas" (`#modal-etiquetas`/`#CONTENEDOR_ETIQUETAS`).

## Impact

- Formulario: `abm/misTareas` (170421183).
- Elementos afectados: `#modal-etiquetas`, `.modal-body` de ese modal, `#CONTENEDOR_ETIQUETAS`.
- Tools MCP: `modificar_control` (estilos de `.modal-body`/`#CONTENEDOR_ETIQUETAS`, nuevo control de
  input de búsqueda) y `crear_evento_control` (evento de filtrado client-side del nuevo input).
- Cambios de BD: sin cambios de esquema (no hay DDL ni INSERT).
- Dependencias nuevas: ninguna (no se agrega ningún webservice/browser/reporte nuevo).
