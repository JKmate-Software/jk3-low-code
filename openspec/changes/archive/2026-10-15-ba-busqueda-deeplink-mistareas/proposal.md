**Tarea JKmate:** #6343 -- Barra de busqueda en tiempo real + deep-link detalleT en abm/misTareas

## Why

Con el tablero kanban de `abm/misTareas` creciendo, encontrar una tarea puntual a simple vista se
vuelve lento, y no existe hoy ninguna forma de compartir un link directo a una tarea (por ejemplo
desde otro formulario o un mensaje) que abra automáticamente su detalle.

## What Changes

- Nuevo input de búsqueda (`barraBusqueda`) en `abm/misTareas` que filtra en tiempo real, en
  cliente, las tareas ya cargadas en `window.tareasMap` -- sin ninguna consulta nueva al servidor.
- Reordenamiento del layout superior del formulario: título/descripción, luego la barra de
  búsqueda centrada, luego los botones existentes (`BTN_FILTROS`, `BTN_ARCHIVADOS`,
  `BTN_REFRESCAR_TAREAS`, `BTN_AGREGAR_TAREA`).
- Soporte de deep-link por querystring `?detalleT=<codigo>`: si el código corresponde a una tarea
  ya cargada en pantalla, se invoca automáticamente `verDetalleTarea(codigo)` al finalizar la
  carga del formulario. Si no corresponde a ninguna tarea cargada, no se muestra error ni se
  intenta buscarla contra el servidor.

## Capabilities

### New Capabilities
- `misTareas/busqueda-tiempo-real-tareas`: filtro en tiempo real sobre las tareas ya cargadas en
  pantalla, vía un input de búsqueda en cliente.
- `misTareas/deeplink-detalle-tarea`: apertura automática del detalle de una tarea a partir de un
  parámetro `detalleT` en la URL, cuando esa tarea ya está cargada en pantalla.

### Modified Capabilities
(ninguna -- no se modifica el comportamiento de capacidades existentes de `misTareas`, solo se
agregan dos nuevas)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/abm/misTareas` (`170421183-misTareas`), ruta completa.
- **Tools MCP para el cambio estructural**: `crear_control` (nuevo INPUT TEXT con clase
  `barraBusqueda`), `mover_control` (reposicionamiento de la zona superior del formulario). Cambios
  de ancho/layout vía propiedad `RESPONSIVE` (clases Bootstrap), no estilos en línea.
  `compilar_y_previsualizar` obligatorio al terminar la tanda de cambios.
- **Eventos**: modificación de `eventos/170421183-FORM_SCRIPTS.js` (lógica de filtrado en tiempo
  real sobre `window.tareasMap`) y del evento de carga del formulario (lectura de
  `RequestJKMT.Query.get("detalleT")` e invocación de `verDetalleTarea`), ambos ya existentes --
  se editan directo, sin `crear_evento_*`.
- **Cambios de BD**: sin cambios de esquema (sin DDL, sin INSERT).
- **Dependencias nuevas**: ninguna -- no se agrega webservice, browser ni reporte nuevo;
  `dependencias/dependencias.json` no requiere actualización.
