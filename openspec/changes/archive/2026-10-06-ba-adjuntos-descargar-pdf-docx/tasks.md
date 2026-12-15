## 1. detalleTicket (170421168) — modal por mensaje (`abrirModalAdjuntos`)

- [x] 1.1 Editar directo `eventos/170421168-FORM_SCRIPTS.js`: en la rama `esPdf` de
  `abrirModalAdjuntos` (hoy un `<iframe>` sin botones), agregar los mismos tres botones que ya usa
  `abrirCarouselTodosAdjuntos` (Vista previa con `toggleVistaPrevia`, Abrir, Descargar con
  `download`) debajo del iframe. Verificar comparando visualmente contra el bloque equivalente de
  `abrirCarouselTodosAdjuntos` en el mismo archivo.
- [x] 1.2 En esa misma función, agregar una rama `esDocx` (detectando extensión `docx`) antes del
  `else` genérico: `<iframe class="iframe-vista-previa">` con `src` armado vía Office Online Viewer
  (o el proveedor elegido) sobre la URL absoluta del adjunto, más los botones Vista previa/Abrir/
  Descargar. Verificar que el `else` genérico (otros tipos de archivo) sigue intacto.
- [x] 1.3 **(Actualizado, ver sección 10)** Verificar manualmente en la instancia local: abrir un
  mensaje con adjunto `.pdf` y confirmar que "Descargar" dispara una descarga real al dispositivo
  (no solo abre el archivo); abrir un mensaje con adjunto `.docx`/`.doc` y confirmar que se ve
  únicamente el botón "Descargar" (sin Vista previa ni Abrir) y que descarga el archivo.
  **Confirmado por el desarrollador: "ya hice las verificaciones manuales y confirmo que está todo
  funcionando".**

## 2. detalleTicket (170421168) — carrusel "todos los adjuntos" (`abrirCarouselTodosAdjuntos`)

- [x] 2.1 Editar directo `eventos/170421168-FORM_SCRIPTS.js`: en la rama `else` actual (hoy agrupa
  PDF y DOCX con Vista previa + Abrir), separar en dos ramas (`esPdf` / `esDocx`) y agregar el botón
  "Descargar" (`download`) en ambas. El `src` de la rama `esDocx` pasa a apuntar al visor externo
  (mismo armado de URL que en 1.2), en vez de al `.docx` directo.
- [x] 2.2 **(Actualizado, ver sección 10)** Verificar manualmente: abrir el carrusel de "todos los
  adjuntos" con al menos un PDF y un DOC/DOCX en el mismo ticket, confirmar que el PDF muestra Vista
  previa + Abrir + Descargar (descarga real), que el DOC/DOCX muestra únicamente Descargar, y que
  navegar con los controles anterior/siguiente del carrusel sigue funcionando. **Confirmado por el
  desarrollador.**

## 3. detalleTicketInterno (170421176) — modal por mensaje (`abrirModalAdjuntos`)

- [x] 3.1 Editar directo `eventos/170421176-FORM_SCRIPTS.js`: mismo cambio que 1.1/1.2 sobre la
  copia de `abrirModalAdjuntos` de este formulario (hoy la rama `esPdf` también es solo un iframe
  sin botones, y el `else` genérico también solo muestra "Abrir" con ícono).
- [x] 3.2 **(Actualizado, ver sección 10)** Verificar manualmente en la instancia local: mismo
  criterio que 1.3 (actualizado), pero desde la vista de operador (mensaje interno y/o público).
  **Confirmado por el desarrollador.**

## 4. detalleTicketInterno (170421176) — carrusel "todos los adjuntos" (`abrirCarouselTodosAdjuntos`)

- [x] 4.1 Editar directo `eventos/170421176-FORM_SCRIPTS.js`: mismo cambio que 2.1 sobre la copia de
  `abrirCarouselTodosAdjuntos` de este formulario.
- [x] 4.2 **(Actualizado, ver sección 10)** Verificar manualmente: mismo criterio que 2.2
  (actualizado), desde la vista de operador. **Confirmado por el desarrollador.**

## 5. Compilación y verificación (protocolo obligatorio)

- [x] 5.1 Correr `compilar_y_previsualizar` para `170421168-detalleTicket` y esperar
  `exitoso: true`, aunque el cambio haya sido solo edición de `.js` de eventos ya existentes (no
  alcanza con guardar el archivo).
- [x] 5.2 Correr `compilar_y_previsualizar` para `170421176-detalleTicketInterno` y esperar
  `exitoso: true`.
- [x] 5.3 Releer en frío (no reusar copia previa) ambos `form.html`/`form.json` buscando los IDs de
  los modales (`modal-adjuntos`, `modal-todos-adjuntos-carousel`) para confirmar que la
  recompilación no rompió ningún control existente.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Actualizar `playwright/specs/detalleTicket.spec.js`: agregar casos que suban/verifiquen
  un adjunto PDF y uno DOCX (si el spec ya tiene fixtures de adjuntos, reutilizarlos) y comprueben
  en ambos visores (modal por mensaje y carrusel de "todos los adjuntos") la presencia de las tres
  acciones (Vista previa, Abrir, Descargar) para los dos tipos de archivo.
- [x] 6.2 Actualizar `playwright/specs/detalleTicketInterno.spec.js` con los mismos casos que 6.1,
  adaptados a la vista de operador.

## 7. Testing con Claude in Chrome

(No aplica — el repo tiene la regla de no usar browser automation / Claude in Chrome en este
proyecto; la verificación interactiva de este change queda cubierta por las tareas de
"Verificación manual" de las secciones 1 a 4 y por Playwright en la sección 6.)

## 8. Scope ampliado a pedido del desarrollador: permitir subir DOCX

(Agregado durante la implementación — ver design.md, nota en Non-Goals. El Non-Goal original de no
tocar `extensionesPermitidas` se revirtió para poder probar el flujo de DOCX subiéndolo directo.)

- [x] 8.1 Agregar `docx` a `extensionesPermitidas` y al `accept` de `#SUBIR_ADJUNTO` (más
  `application/vnd.openxmlformats-officedocument.wordprocessingml.document` a
  `obtenerMimeTypePorExtension`) en `eventos/170421168-FORM_SCRIPTS.js`.
- [x] 8.2 Mismo cambio en `eventos/170421176-FORM_SCRIPTS.js` (`#SUBIR_ADJUNTOS`).
- [x] 8.3 Compilar ambos formularios (`170421168`, `170421176`) — ambos `exitoso: true`.

## 9. Bloqueantes confirmados — RESUELTOS vía cambio de alcance (ver sección 10)

Hallazgos confirmados probando en el entorno real (ver design.md, Risks). Ninguno se resolvió de la
forma originalmente prevista (cambio de backend) — en cambio, se achicó el alcance de DOCX/DOC y se
implementó una excepción puntual para PDF. Ver sección 10 para el detalle de qué se hizo en cada
caso.

- [x] 9.1 **Vista previa de DOCX rota (bloqueante de infra — HTTPS):** RESUELTO no arreglando el
  bloqueante sino sacando la Vista previa de DOCX/DOC por completo (design.md, Decisión #2
  abandonada / Decisión #5). El bloqueante de HTTPS en sí sigue sin resolverse del lado de
  infraestructura — queda documentado en design.md como posible follow-up si en el futuro se quiere
  recuperar una vista previa para estos archivos.
- [x] 9.2 **"Descargar" no descarga, cross-origin real:** RESUELTO para PDF con una excepción
  puntual confirmada por el desarrollador: `fetch` + `Blob` en vez de `<a download>` (design.md,
  Decisión #4). Para DOC/DOCX no hizo falta el mismo arreglo — confirmado que navegar directo a la
  URL ya dispara una descarga (el navegador no puede renderizar el archivo), así que `<a download>`
  simple alcanza ahí.
- [x] 9.3 **"Abrir" en DOCX no muestra nada visible:** RESUELTO sacando el botón "Abrir" de DOCX/DOC
  por completo en vez de arreglar su comportamiento (design.md, Decisión #5) — ya no hay un botón
  "Abrir" roto que mostrar.

## 10. Simplificación final a pedido del desarrollador (DOCX solo Descargar + Descargar real para PDF)

Agregado durante la implementación, tras probar en el entorno real (ver design.md, Decisions #4/#5/#6
y Risks). Reemplaza el enfoque original de las secciones 1-4 (paridad de tres acciones PDF/DOCX vía
visor externo) por el enfoque final descripto abajo.

- [x] 10.1 En `abrirModalAdjuntos` y `abrirCarouselTodosAdjuntos` de ambos formularios, simplificar
  la rama DOC/DOCX a mostrar únicamente el botón "Descargar" (sacar el botón Vista previa, el
  `<iframe>` del visor externo, y el link "Abrir"). Extender la detección de extensión a `docx` **y**
  `doc` (antes solo `docx`).
- [x] 10.2 En `construirMensaje()` de ambos formularios, agregar `esDocAdjunto` para que un primer
  adjunto DOC/DOCX use el mismo bloque ícono+nombre que PDF (en vez de caer en el `<img>` genérico),
  con ícono `text-primary` (azul) en vez de `text-danger` (rojo).
- [x] 10.3 Extender `extensionesPermitidas`, el `accept` de `#SUBIR_ADJUNTO`/`#SUBIR_ADJUNTOS` y
  `obtenerMimeTypePorExtension` para incluir `doc` además de `docx` (complementa la tarea 8, que solo
  había agregado `docx`), en ambos formularios.
- [x] 10.4 Implementar `descargarArchivo(ruta, nombreArchivo)` (fetch + Blob) en ambos
  `FORM_SCRIPTS.js` y usarla desde el botón "Descargar" de PDF (modal y carrusel, ambos
  formularios) en vez de `<a download>` — excepción puntual a la regla de "no fetch/XMLHttpRequest
  directo" de `AGENTS.md`, **confirmada explícitamente por el desarrollador**, documentada con un
  comentario en el código y en design.md (Decisión #4). DOC/DOCX no necesitó este cambio: confirmado
  que `<a href=... download>` simple ya dispara la descarga para ese tipo de archivo.
- [x] 10.5 Compilar ambos formularios (`170421168`, `170421176`) tras estos cambios — ambos
  `exitoso: true`.
- [x] 10.6 Reescribir `specs/detalle_ticket/acciones-adjuntos-pdf-docx/spec.md` y
  `specs/detalle_ticket_interno/acciones-adjuntos-pdf-docx/spec.md` para reflejar el comportamiento
  final (Descargar real de PDF, DOC/DOCX solo Descargar, miniatura de chat con ícono azul) en vez del
  plan original de paridad de tres acciones vía visor externo.
- [x] 10.7 Actualizar y correr `playwright/specs/detalleTicket.spec.js` y
  `playwright/specs/detalleTicketInterno.spec.js` con los casos del comportamiento final (DOCX/DOC
  solo Descargar sin Vista previa/Abrir; PDF con descarga real verificada vía
  `page.waitForEvent('download')`; miniatura de chat con ícono azul para DOC/DOCX).
  `detalleTicket.spec.js`: **9/9 tests pasan**, incluidos los 4 nuevos/reescritos de esta sección.
  `detalleTicketInterno.spec.js`: **9 passed / 7 failed** — los 4 tests nuevos de esta capability
  (miniatura DOC/DOCX, PDF descarga real en modal, DOCX solo Descargar, carrusel PDF+DOCX) **pasan
  los 4**; los 7 que fallan son el mismo problema pre-existente y no relacionado ya documentado en
  sesiones anteriores de este change (`#BTN_VINCULAR_TAREA`/`#BTN_VINCULAR_TAREA_NUEVA` no aparecen,
  timeout de 30s, feature de vinculación de tareas de un change distinto) — confirmado reproducible
  en dos corridas separadas, no es flakiness ni una regresión de este change.
