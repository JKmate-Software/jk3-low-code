## 1. misTareas (170421183)

- [x] 1.1 Agregar `txt` a `extensionesPermitidas` en `eventos/*-FORM_SCRIPTS.js` de `misTareas` y
      verificar que un archivo `.txt` ya no dispare el mensaje de error de formato no permitido al
      adjuntarlo desde `#modal-adjuntar-archivos-tarea`.
- [x] 1.2 Agregar `esTxt(nombreArchivo)` y actualizar `obtenerMimeTypePorExtension` para devolver
      `text/plain` en `.txt`; verificar con un caso de prueba manual (consola del navegador o
      `console.log`) que `obtenerMimeTypePorExtension('txt')` devuelve `text/plain`.
- [x] 1.3 Actualizar la función de render del carrusel de adjuntos de tarea
      (`#modal-todos-adjuntos-carousel-tarea` / `#carousel-todos-adjuntos-tarea-inner`) para que un
      `.txt` traiga su contenido vía `fetch` + `.text()` y lo muestre en un bloque con scroll
      (`overflow-y: auto`), manteniendo la acción "Descargar"; verificar abriendo el carrusel en un
      adjunto `.txt` persistido y confirmando que se ve el texto sin tener que descargarlo primero.
- [x] 1.4 Si el cambio de 1.3 no requiere ningún control nuevo (panel/botón), dejarlo así — no usar
      `crear_control` sin necesidad real. Si en la implementación aparece la necesidad de un
      control nuevo, crearlo con la tool MCP correspondiente (`crear_control`) y correr
      `compilar_y_previsualizar`, verificando `exitoso: true` y revisando `form.json`/`form.html`
      con una lectura fresca antes de continuar.

## 2. detalleTicket (170421168)

- [x] 2.1 Agregar `txt` a `extensionesPermitidas` en `eventos/*-FORM_SCRIPTS.js` de `detalleTicket`
      y verificar que un archivo `.txt` ya no dispare el mensaje de error de formato no permitido.
- [x] 2.2 Agregar `esTxt(nombreArchivo)` y actualizar `obtenerMimeTypePorExtension` para devolver
      `text/plain` en `.txt`.
- [x] 2.3 Actualizar `abrirModalAdjuntos` para que un `.txt` traiga su contenido vía `fetch` +
      `.text()` y lo muestre en un bloque con scroll, manteniendo "Descargar"; verificar abriendo
      el modal por mensaje en un `.txt` adjunto a un mensaje existente.
- [x] 2.4 Actualizar `abrirCarouselTodosAdjuntos` con el mismo tratamiento que 2.3, verificando
      que no se pierde `indexInicial` al abrir en un `.txt`.
- [x] 2.5 Actualizar `construirMensaje` para que la miniatura de un primer adjunto `.txt` use el
      bloque ícono+nombre (igual que PDF/DOCX) en vez de `<img>`; verificar enviando un mensaje con
      un `.txt` adjunto y confirmando que la burbuja no intenta renderizarlo como imagen.
- [x] 2.6 Si alguna de las tareas anteriores requiere un control nuevo, crearlo con la tool MCP
      correspondiente y correr `compilar_y_previsualizar`, verificando `exitoso: true` y revisando
      `form.json`/`form.html` con una lectura fresca.

## 3. detalleTicketInterno (170421176)

- [x] 3.1 Agregar `txt` a `extensionesPermitidas` en `eventos/*-FORM_SCRIPTS.js` de
      `detalleTicketInterno` y verificar que un archivo `.txt` ya no dispare el mensaje de error de
      formato no permitido.
- [x] 3.2 Agregar `esTxt(nombreArchivo)` y actualizar `obtenerMimeTypePorExtension` para devolver
      `text/plain` en `.txt`.
- [x] 3.3 Actualizar `abrirModalAdjuntos` para que un `.txt` traiga su contenido vía `fetch` +
      `.text()` y lo muestre en un bloque con scroll, manteniendo "Descargar"; verificar abriendo
      el modal por mensaje en un `.txt` adjunto a un mensaje existente.
- [x] 3.4 Actualizar `abrirCarouselTodosAdjuntos` con el mismo tratamiento que 3.3, verificando
      que no se pierde `indexInicial` al abrir en un `.txt`.
- [x] 3.5 Actualizar `construirMensaje` para que la miniatura de un primer adjunto `.txt` use el
      bloque ícono+nombre (igual que PDF/DOCX) en vez de `<img>`; verificar enviando un mensaje con
      un `.txt` adjunto y confirmando que la burbuja no intenta renderizarlo como imagen.
- [x] 3.6 Si alguna de las tareas anteriores requiere un control nuevo, crearlo con la tool MCP
      correspondiente y correr `compilar_y_previsualizar`, verificando `exitoso: true` y revisando
      `form.json`/`form.html` con una lectura fresca.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar `playwright/specs/misTareas.spec.js` (crearlo si no existe) con un caso que
      adjunte un `.txt` en el detalle de tarea y verifique que se acepta, y otro que abra el
      carrusel sobre un adjunto `.txt` persistido y verifique que se muestra el contenido de texto
      en pantalla sin necesidad de descargarlo.
- [x] 4.2 Actualizar `playwright/specs/detalleTicket.spec.js` (crearlo si no existe) con casos
      equivalentes a 4.1 para el modal por mensaje (`abrirModalAdjuntos`) y el carrusel
      (`abrirCarouselTodosAdjuntos`).
- [x] 4.3 Actualizar `playwright/specs/detalleTicketInterno.spec.js` (crearlo si no existe) con
      casos equivalentes a 4.2 para la vista interna/operador.

## 5. Verificación manual

- [x] 5.1 Confirmar visualmente (captura o descripción explícita) que el bloque de texto de un
      `.txt` largo muestra scroll interno sin expandir el modal/carrusel más allá del tamaño
      habitual, en los tres formularios — layout no cubierto por Playwright. Confirmado por el
      desarrollador (2026-11-18): el scroll se comporta como se espera en los tres formularios.
