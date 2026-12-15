## 1. Handler de paste en el textarea de comentario

- [x] 1.1 En `eventos/170421183-FORM_SCRIPTS.js`, agregar una función `manejarPasteComentario(event)`
      que: lea `event.originalEvent.clipboardData.items`, busque el primer `item.type` que empiece
      con `image/`, y si lo encuentra, llame `$("#modal-adjuntar-archivos-tarea").show()` seguido de
      `agregarArchivoDesdeAdjunto({ files: [item.getAsFile()] })`. Si no hay ningún item de imagen, no
      hacer nada (dejar que el pegado de texto siga su curso normal). Verificar con una lectura del
      archivo que la función quedó declarada en `SCRIPT` junto al resto de funciones de adjuntos.
- [x] 1.2 En `eventos/170421183-FORM_ONLOAD.js`, registrar el listener delegado
      `$(document).on('paste', '#textarea-comentario', manejarPasteComentario)`. Verificar
      releyendo el archivo que el binding quedó agregado sin duplicar ningún binding existente sobre
      `#textarea-comentario`.
- [x] 1.3 Como estos son cambios de código de eventos ya existentes (no se crean controles ni eventos
      nuevos), no corresponde ninguna tool MCP de estructura — se edita el `.js` directo. Igual,
      correr `compilar_y_previsualizar(170421183)` al final del lote y confirmar `exitoso: true`
      antes de dar la tarea por terminada (protocolo obligatorio de compilación del formulario, se
      aplica también a ediciones de eventos existentes).

## 2. Testing automatizado (Playwright)

- [x] 2.1 En `playwright/specs/mistareas.spec.js` (crear el archivo si todavía no existe para este
      formulario), agregar un caso que abra el detalle de una tarea, simule un evento `paste` sobre
      `#textarea-comentario` con un `DataTransfer`/`clipboardData` que incluya un `image/png` (vía
      `page.evaluate` despachando un `ClipboardEvent` sintético), y verifique que
      `#modal-adjuntar-archivos-tarea` queda visible y que la grilla de adjuntos precargados muestra
      una fila nueva.
- [x] 2.2 En el mismo spec, agregar un caso que pegue texto plano (sin imagen) en
      `#textarea-comentario` y verifique que el texto se inserta normalmente y que
      `#modal-adjuntar-archivos-tarea` NO se abre.

## 3. Verificación manual

- [x] 3.1 Con el desarrollador: abrir `misTareas` en el navegador, copiar una captura de pantalla real
      al portapapeles del sistema operativo, pegarla en `#textarea-comentario` de una tarea y
      confirmar visualmente que se abre el modal de adjuntos con la imagen precargada, y que al
      enviar el comentario el adjunto queda vinculado igual que uno cargado manualmente. Requiere
      confirmación explícita del desarrollador (captura o descripción de lo visto).
