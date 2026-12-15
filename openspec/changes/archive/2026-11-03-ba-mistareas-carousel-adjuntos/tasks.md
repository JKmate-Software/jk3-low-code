## 1. Modal carrousel (estructura)

- [x] 1.1 Con `crear_control`, agregar el modal `#modal-todos-adjuntos-carousel-tarea` en
      `170421183-misTareas/form.html`, análogo al control `CONTROL_FORM_17042100` de
      `170421168-detalleTicket` (Bootstrap carousel `#carouselTodosAdjuntosTarea` con
      `#carousel-todos-adjuntos-tarea-inner`, botones `.carousel-control-prev`/
      `.carousel-control-next` con `data-bs-target="#carouselTodosAdjuntosTarea"`). Verificar con
      `compilar_y_previsualizar` (`exitoso: true`) y releer el `ID` del control nuevo en
      `form.html`.
- [x] 1.2 Con `eliminar_control`, quitar el modal viejo `#modal-adjunto-tarea` y su `<img
      id="img-adjunto-tarea">` (controles `17042444`/`17042445`) una vez verificado que no hay
      otro caller (ver tarea 2.3). Verificar con `compilar_y_previsualizar` y releer `form.html`
      confirmando que los IDs viejos ya no existen.

## 2. Lógica JS

- [x] 2.1 En `170421183-FORM_SCRIPTS.js`, modificar `recargarAdjuntos()` (~línea 2271) para
      guardar la lista completa de adjuntos de la tarea en una variable de módulo (ej.
      `window.todosLosAdjuntosTarea`) antes de armar el grid, siguiendo el mismo patrón que
      `window.todosLosAdjuntos` en `detalleTicket`. Verificar abriendo el detalle de una tarea con
      adjuntos y confirmando en consola que la variable queda poblada con el array esperado.
- [x] 2.2 Crear la función `abrirCarouselTodosAdjuntosTarea(indexInicial)` en
      `170421183-FORM_SCRIPTS.js` (sección `SCRIPT`), calcada de `abrirCarouselTodosAdjuntos` de
      `170421168-FORM_SCRIPTS.js` (~línea 1090): reconstruir
      `#carousel-todos-adjuntos-tarea-inner` con un `.carousel-item` por adjunto de
      `window.todosLosAdjuntosTarea`, marcando `active` el de `indexInicial`, con el mismo
      tratamiento por extensión (imagen/PDF con vista previa+Abrir+Descargar/docx con
      Descargar/otros con Abrir), ocultando ambas flechas (`d-none`) cuando
      `todosLosAdjuntosTarea.length === 1` y mostrándolas si hay más de uno, y finalizando con
      `$("#modal-todos-adjuntos-carousel-tarea").show()`. Verificar manualmente abriendo una tarea
      con un único adjunto (sin flechas visibles) y otra con 3+ adjuntos (flechas visibles,
      navegación funcional).
- [x] 2.3 En `recargarAdjuntos()`, reemplazar el onclick de cada miniatura (hoy
      `abrirModalAdjunto(url, nombre)` para imágenes o `window.open(urlCompleta, '_blank')` para
      el resto, ~línea 2249-2322) por
      `onclick="abrirCarouselTodosAdjuntosTarea(${index})"` pasando el índice del adjunto dentro
      de `todosLosAdjuntosTarea`. Confirmar con `search_objects`/`get_dependencies` sobre el
      formulario que `abrirModalAdjunto` no tiene otro invocador antes de eliminarla; si lo
      tuviera, dejarla y anotarlo como hallazgo en vez de borrarla a ciegas.
- [x] 2.4 Eliminar la función `abrirModalAdjunto(url, nombre)` (~línea 2249) ya sin invocadores
      (confirmado en 2.3). Verificar con `compilar_y_previsualizar` y una búsqueda de texto sobre
      el `.js` compilado confirmando que el nombre ya no aparece.

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/misTareas.spec.js` (crear si no existe, o agregar casos si ya
      existe), cubrir: abrir el detalle de una tarea con un único adjunto y verificar que el
      carrousel abre sin flechas de navegación visibles.
- [x] 3.2 Mismo spec: abrir el detalle de una tarea con dos o más adjuntos, clickear uno que no
      sea el primero, y verificar que el carrousel abre posicionado en ese adjunto con ambas
      flechas visibles, y que navegar con "siguiente"/"anterior" muestra el adjunto esperado.
- [x] 3.3 Mismo spec: verificar que un adjunto no-imagen (PDF o docx) entra al carrousel con su
      tratamiento específico (vista previa/botón Descargar) en vez de abrirse en pestaña nueva.

## 4. Verificación manual

- [x] 4.1 Confirmar visualmente (con captura o descripción explícita) que el modal carrousel de
      `misTareas` respeta el mismo estilo visual que el de `detalleTicket` (mismo look del
      carousel, botones y flechas), ya que esa equivalencia visual no queda cubierta por los
      specs de Playwright de 3.1-3.3.
