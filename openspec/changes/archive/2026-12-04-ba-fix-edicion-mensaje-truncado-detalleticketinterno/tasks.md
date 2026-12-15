## 1. Fix en FORM_SCRIPTS de abm/detalleTicketInterno

- [x] 1.1 En `170421176-FORM_SCRIPTS.js`, función `abrirModalControlesMsj`, rama `accion === "editar"`:
      reemplazar la precarga de `#textarea-editar-mensaje` (hoy `$('#mensaje-{codMensaje}
      .mb-0.small').text().trim()`, que lee el DOM ya renderizado con Markdown, truncado visual y el
      botón "Ver más") por `window.datosMensajesChat[codMensaje].texto` (texto original crudo, ya
      poblado en `construirMensaje` desde `hito.TEXTO_HITO`). Comentar la línea reemplazada con fecha
      y autor (`// comentado 2026-11-27 BAUTISTAR (ba-fix-edicion-mensaje-truncado-detalleticketinterno) - ...`),
      sin borrarla, según la convención del repo. Verificar manteniendo el `.trim()`/fallback a
      cadena vacía para no romper el caso de mensaje corto (`texto || ""`).
- [x] 1.2 Correr `compilar_y_previsualizar` tras el cambio (obligatorio aunque sea edición de un
      evento ya existente) y esperar `exitoso: true`.
- [x] 1.3 Releer en frío `170421176-FORM_SCRIPTS.js` vía el VFS buscando la función
      `abrirModalControlesMsj` puntual para confirmar que el cambio quedó persistido tal como se
      escribió.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Crear/actualizar `playwright/specs/detalleTicketInterno.spec.js` con un caso: enviar un
      mensaje largo (que supere el umbral de `evaluarBotonesVerMas`, ~20% del alto de viewport) en el
      chat de hitos, presionar "Editar" y verificar que el valor de `#textarea-editar-mensaje` sea
      exactamente el texto original (sin la substring "Ver más" ni espacios de más al final).
- [x] 2.2 Agregar un caso de control: editar un mensaje corto (sin truncado) y verificar que el
      textarea siga precargando el texto completo igual que antes del fix.
- [x] 2.3 Agregar un caso: expandir el mensaje largo con "Ver más" (quedar en "Ver menos") antes de
      presionar "Editar", y verificar que el textarea cargue el mismo texto completo que en el caso
      colapsado (2.1).

## 3. Verificación manual

- [x] 3.1 Verificación manual en la instancia real: editar un mensaje largo colapsado, confirmar
      visualmente que el textarea no muestra "Ver más" ni espacios de relleno, guardar sin modificar
      y confirmar que el mensaje persistido (recargando el chat) conserva el texto original completo.
      Requiere confirmación del desarrollador (captura o descripción explícita de lo visto).
