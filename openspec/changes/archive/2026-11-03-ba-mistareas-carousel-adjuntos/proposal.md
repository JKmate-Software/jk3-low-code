**Tarea JKmate:** #6610 -- Carrousel de adjuntos en detalle de tarea (abm/misTareas) - igualar a abm/detalleTicket

## Why

En el detalle de una tarea (`abm/misTareas`), al clickear un adjunto de la sección "Archivos
adjuntos" se abre `#modal-adjunto-tarea`, un modal simple de una sola imagen sin navegación (y los
adjuntos no-imagen ni siquiera entran al modal: se abren en pestaña nueva). `abm/detalleTicket` y
`abm/detalleTicketInterno` ya resuelven esto con un modal carrousel que soporta todos los tipos de
archivo y permite navegar entre todos los adjuntos. Hay que igualar ese comportamiento en
`misTareas`.

## What Changes

- Reemplazar `abrirModalAdjunto(url, nombre)` y el modal `#modal-adjunto-tarea` /
  `#img-adjunto-tarea` por un modal carrousel (`#modal-todos-adjuntos-carousel-tarea` /
  `#carouselTodosAdjuntosTarea` / `#carousel-todos-adjuntos-tarea-inner`), replicando el patrón de
  `abrirCarouselTodosAdjuntos` de `detalleTicket`.
- El onclick de cada miniatura en `recargarAdjuntos()` pasa a invocar la nueva función de apertura
  del carrousel con el índice del adjunto dentro de la lista completa, en vez de distinguir
  imagen/no-imagen.
- El carrousel soporta los mismos tipos que la referencia: imagen (`<img>`), PDF (vista previa con
  iframe + botones "Abrir"/"Descargar"), docx (botón "Descargar") y otros formatos (link "Abrir" en
  pestaña nueva).
- Las flechas de navegación (`.carousel-control-next`/`.carousel-control-prev`) se ocultan
  (`d-none`) cuando la tarea tiene un único adjunto, y se muestran cuando tiene más de uno.
- Sin cambios en `recargarAdjuntos` (fuente de datos), `eliminarAdjunto`, `actualizarBadgeAdjuntos`
  ni en el webservice `GET_ARCHIVO_ASIGNACION`.

## Capabilities

### New Capabilities
- `misTareas/carrousel-adjuntos-detalle-tarea`: modal carrousel para visualizar y navegar los
  adjuntos ya persistidos de una tarea (reemplaza el modal de una sola imagen actual).

### Modified Capabilities
(ninguna — no cambia el comportamiento de `modal-adjuntos-detalle-tarea`, que es el modal de carga
de adjuntos nuevos, no el de visualización)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/` (`COD_PROCESO_SISTEMA
  170421183`):
  - `eventos/170421183-FORM_SCRIPTS.js`: reemplazo de `abrirModalAdjunto` (~línea 2249) por la
    nueva función de apertura del carrousel; ajuste del onclick armado en `recargarAdjuntos()`
    (~línea 2271-2322).
  - `form.html` / `form.json` (solo lectura, se regeneran): el modal `#modal-adjunto-tarea` actual
    (controles `17042444`/`17042445`) se reemplaza por un modal Bootstrap carousel nuevo, análogo
    al control `17042100` de `170421168-detalleTicket`.
- **Tools MCP para el cambio estructural**: `crear_control`/`modificar_control`/`eliminar_control`
  para el modal/carousel nuevo, seguido de `compilar_y_previsualizar` (obligatorio también si solo
  se edita el `.js` de un evento ya existente).
- **Formularios de referencia (no se modifican)**: `170421168-detalleTicket` y
  `170421176-detalleTicketInterno` (función `abrirCarouselTodosAdjuntos`, modal
  `#modal-todos-adjuntos-carousel`).
- **Cambios de BD**: sin cambios de esquema (no hay DDL ni INSERT -- el webservice
  `GET_ARCHIVO_ASIGNACION` no se modifica).
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
