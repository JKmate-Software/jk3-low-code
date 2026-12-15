## Context

Ver `proposal.md` - Why. El patrón a replicar ya existe en `170421168-detalleTicket`: función
`abrirCarouselTodosAdjuntos(indexInicial)` (`170421168-FORM_SCRIPTS.js` ~línea 1090) + modal
Bootstrap carousel (`#modal-todos-adjuntos-carousel` > `#carouselTodosAdjuntos` >
`#carousel-todos-adjuntos-inner`, control `CONTROL_FORM_17042100`). En `misTareas`
(`170421183-FORM_SCRIPTS.js`), hoy `recargarAdjuntos()` (~línea 2271) arma el listado y cada
miniatura invoca `abrirModalAdjunto(url, nombre)` (~línea 2249) si es imagen, o `window.open` si
no lo es; el modal actual es `#modal-adjunto-tarea` con un único `<img id="img-adjunto-tarea">`
(controles `17042444`/`17042445`).

## Goals / Non-Goals

**Goals:**
- Reusar el mismo patrón de `detalleTicket` (misma lógica de render por tipo de archivo, mismo
  mecanismo de flechas/`d-none`), adaptado a los IDs propios de `misTareas` y a la lista de
  adjuntos que ya arma `recargarAdjuntos()`.

**Non-Goals:**
- No se extrae una función/control compartido entre `detalleTicket` y `misTareas` — cada
  formulario Low-Code mantiene su propia copia del control y del evento, igual que ya ocurre hoy
  entre `detalleTicket` y `detalleTicketInterno` (dos formularios separados, mismo patrón
  duplicado). Unificarlos en un control común queda fuera de este change.
- No se toca `#modal-adjuntar-archivos-tarea` (carga de adjuntos nuevos) ni la capability
  `modal-adjuntos-detalle-tarea` ya existente.

## Decisions

- **Nombrar los IDs nuevos con sufijo `-tarea`** (`#modal-todos-adjuntos-carousel-tarea`,
  `#carouselTodosAdjuntosTarea`, `#carousel-todos-adjuntos-tarea-inner`) en vez de reusar
  literalmente los IDs de `detalleTicket` (`#modal-todos-adjuntos-carousel`, etc.) — son
  formularios distintos con DOM propio; reusar el mismo ID textual no aporta nada y sería
  confuso al leer el HTML de `misTareas` junto al de otro formulario abierto en paralelo durante
  debugging.
- **Nueva función `abrirCarouselTodosAdjuntosTarea(indexInicial)`** en
  `170421183-FORM_SCRIPTS.js`, calcada de `abrirCarouselTodosAdjuntos` de `detalleTicket`
  (mismo criterio de render por extensión: imagen/PDF/docx/otros, mismo manejo de
  `d-none` en las flechas cuando `length === 1`), tomando como fuente la lista ya cargada por
  `recargarAdjuntos()` en vez de duplicar la llamada a `GET_ARCHIVO_ASIGNACION`.
- **`recargarAdjuntos()` pasa a guardar la lista completa de adjuntos** en una variable de módulo
  (ej. `window.todosLosAdjuntosTarea`, mismo patrón que `window.todosLosAdjuntos` en
  `detalleTicket`) para que el carrousel pueda navegar sin volver a pedirla al webservice, y cada
  miniatura invoca `onclick="abrirCarouselTodosAdjuntosTarea(${index})"` con su índice en esa
  lista, reemplazando la distinción imagen/no-imagen actual.
- **Eliminar `abrirModalAdjunto` y el modal `#modal-adjunto-tarea`** en vez de dejarlos en paralelo
  sin uso — el `AGENTS.md` del repo pide no dejar código muerto; si se prefiere conservarlo
  comentado por algún motivo puntual, debe llevar el comentario con fecha + desarrollador que
  pide `jk3-javascript-conventions`.

## Risks / Trade-offs

- [Duplicar la lógica de render por tipo de archivo entre `detalleTicket` y `misTareas` implica
  que un fix futuro en una no se propaga a la otra] → Mitigación: es el mismo riesgo que ya existe
  hoy entre `detalleTicket` y `detalleTicketInterno`; no se resuelve en este change (ver
  Non-Goals), pero queda documentado para una eventual propuesta de unificación.
- [El reemplazo de `abrirModalAdjunto` podría romper algún otro punto del código que todavía la
  invoque] → Mitigación: la tarea original ya identifica como único invocador el onclick armado
  en `recargarAdjuntos()`; `search_objects`/`get_dependencies` sobre el formulario confirma antes
  de eliminarla si hay otro caller.
