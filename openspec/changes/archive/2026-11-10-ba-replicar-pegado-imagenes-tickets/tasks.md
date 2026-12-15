## 1. detalleTicket (COD_PROCESO_SISTEMA 170421168)

- [x] 1.1 Releer `170421168-FORM_SCRIPTS.js` (función `agregarArchivoDesdeAdjunto`, línea ~1190) y
  confirmar que acepta `{ files: [...] }` con un `File`/`Blob` de imagen sin cambios, igual que la
  invocación que hace `manejarPasteComentario` en `misTareas` (`170421183-FORM_SCRIPTS.js`, línea
  ~2751).
- [x] 1.2 Agregar en `170421168-FORM_SCRIPTS.js` una función `manejarPasteComentario` (SCRIPT,
  camelCase) que: lea `event.originalEvent.clipboardData.items`, tome el primer item con
  `type.startsWith('image/')`, abra `#modal-adjuntar-archivos` y llame a
  `agregarArchivoDesdeAdjunto({ files: [item.getAsFile()] })`; si no hay ninguna imagen, no hacer
  nada (dejar que el paste de texto ocurra normalmente).
- [x] 1.3 Editar `170421168-FORM_ONLOAD.js` para bindear
  `$(document).on('paste', '#textarea-comentario', manejarPasteComentario);` (mismo patrón que la
  línea 91 de `170421183-FORM_ONLOAD.js`).
- [x] 1.4 Correr `compilar_y_previsualizar` sobre `detalleTicket` y verificar `exitoso: true`.

## 2. detalleTicketInterno (COD_PROCESO_SISTEMA 170421176)

- [x] 2.1 Releer `170421176-FORM_SCRIPTS.js` (función `agregarArchivoDesdeAdjunto`, línea ~1739) y
  confirmar que acepta `{ files: [...] }` con un `File`/`Blob` de imagen sin cambios.
- [x] 2.2 Agregar en `170421176-FORM_SCRIPTS.js` la función (o funciones) de manejo de paste
  equivalente a 1.2, de forma que se dispare tanto desde `#textarea-comentario` como desde
  `#textarea-comentario-interno`, abriendo `#modal-adjuntar-archivos` y llamando a
  `agregarArchivoDesdeAdjunto` en ambos casos.
- [x] 2.3 Editar `170421176-FORM_ONLOAD.js` para bindear el listener de `paste` en
  `#textarea-comentario` y en `#textarea-comentario-interno`.
- [x] 2.4 Correr `compilar_y_previsualizar` sobre `detalleTicketInterno` y verificar `exitoso: true`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 En `playwright/specs/detalleTicket.spec.js` (crear si no existe), agregar un caso que
  simule pegar una imagen en `#textarea-comentario` (vía `clipboardData`/evento `paste` sintético o
  helper equivalente ya usado en specs existentes de pegado de imagen) y verifique que
  `#modal-adjuntar-archivos` se abre y la grilla de adjuntos recibe una fila nueva.
- [x] 3.2 Agregar un caso en el mismo spec que pegue texto plano en `#textarea-comentario` y verifique
  que `#modal-adjuntar-archivos` NO se abre y el texto queda insertado en el textarea.
- [x] 3.3 En `playwright/specs/detalleTicketInterno.spec.js` (crear si no existe), replicar los dos
  casos anteriores para `#textarea-comentario`, y agregar el mismo par de casos para
  `#textarea-comentario-interno`.

## 4. Verificación manual

- [x] 4.1 Con el desarrollador: pegar una captura de pantalla real en `detalleTicket` y en
  `detalleTicketInterno` (en ambos textareas de este último) contra la instancia DESARROLLO,
  confirmando visualmente (captura) que la imagen queda precargada en la grilla de adjuntos y que el
  envío del comentario/nota la adjunta correctamente.
