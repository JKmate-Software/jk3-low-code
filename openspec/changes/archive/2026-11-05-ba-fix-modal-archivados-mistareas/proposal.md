**Tarea JKmate:** #6655 -- Fix búsqueda, tamaño fijo y estilos del modal de archivados en abm/misTareas

## Why

En `abm/misTareas`, el modal de "archivados" (`#modal-archivados`) tiene la barra de búsqueda rota
(no filtra `GRID_ARCHIVADOS`) y cambia de tamaño cada vez que se busca o se reordena, porque el alto
se recalcula según el contenido filtrado en vez de quedar fijo. Además no comparte el estilo (scroll
interno, wrap de la columna de nombre) que sí tiene correctamente resuelto el modal de "tareas
columna" (`#modal-tareas-columna`). Por su parte, `#modal-tareas-columna` todavía muestra la barra de
búsqueda nativa de DataTables (`dataTables_filter`), que no se usa porque el filtrado real ya lo hace
el input custom existente (`misTareas/busqueda-orden-modal-tareas-columna`).

## What Changes

- Arreglar la barra de búsqueda de `#modal-archivados` (`CONTROL_FORM_170422488`) para que filtre
  correctamente `GRID_ARCHIVADOS`.
- Fijar el tamaño (alto/ancho) de `#modal-archivados` y `#modal-tareas-columna` para que no cambie al
  usar el select de orden ni la barra de búsqueda, sin importar la cantidad de resultados.
- Igualar el estilo de `#modal-archivados` al de `#modal-tareas-columna`: scroll interno dentro del
  modal y wrap con las mismas clases custom en la columna de nombre.
- Dar borde propio sin esquinas redondeadas a la cabecera de `GRID_ARCHIVADOS`
  (`#GRID_ARCHIVADOS .row:first-child`, borde izquierdo/derecho + `border-radius: 0 !important`) y
  quitar el `border-radius` de la regla genérica compartida
  (`.dataTables_wrapper.dt-bootstrap4 > .row:first-child`) para que tampoco redondee la cabecera de
  `GRID_TAREAS_COLUMNA`; además, sacarle el padding al panel `CONTROL_FORM_170772640` (buscador/orden
  de `#modal-tareas-columna`).
- Ocultar en `#modal-tareas-columna` la barra de búsqueda nativa de DataTables (`dataTables_filter`
  de `GRID_TAREAS_COLUMNA`), dejando visible solo el input custom de búsqueda.

## Capabilities

### New Capabilities
- `misTareas/busqueda-modal-archivados`: filtrado funcional de `GRID_ARCHIVADOS` desde el input
  "Buscar" (`CONTROL_FORM_170422488`) de `#modal-archivados`.
- `misTareas/dimensionamiento-fijo-modales-tareas`: tamaño fijo (alto/ancho) de `#modal-archivados` y
  `#modal-tareas-columna` ante cambios de búsqueda/orden, y paridad de estilos (scroll interno, wrap
  de columna de nombre) entre ambos modales.

### Modified Capabilities
- `misTareas/busqueda-orden-modal-tareas-columna`: se agrega el requisito de ocultar la barra de
  búsqueda nativa de DataTables (`dataTables_filter`) en `#modal-tareas-columna`, ya que el requisito
  existente solo dejó de forzar su posición vía CSS pero no pedía ocultarla.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/` -- eventos de
  `#modal-archivados` y `#modal-tareas-columna` en `eventos/170421183-FORM_SCRIPTS.js`
  (`recargarTareas()`, wiring del input `CONTROL_FORM_170422488` vía `moverBusqueda()` de
  `Plantillas/Portal de Tickets/plantilla.js`, y la lógica de `abrirModalTareasColumna()` /
  `filtrarTareasColumna()`), más CSS/propiedades de los controles `#modal-archivados` /
  `#modal-tareas-columna` (clases responsive, no estilos en línea).
- **Tools MCP para el cambio estructural**: `modificar_control` (clases/propiedades de los modales y
  de `GRID_ARCHIVADOS`/`GRID_TAREAS_COLUMNA`), edición directa de los `.js` de eventos ya existentes
  (no requieren `crear_evento_*`), seguido de `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de esquema -- el filtrado y el tamaño fijo se resuelven en el cliente
  (DataTables / CSS), sin tocar `GET_ASIGNACION_DESARROLLADORES` ni ningún otro procedure.
- **Dependencias nuevas**: ninguna -- no se agregan webservices/browsers/reportes nuevos.
