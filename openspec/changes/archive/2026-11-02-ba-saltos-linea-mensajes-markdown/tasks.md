## 1. `abm/detalleTicket`

- [x] 1.1 En `eventos/170421168-FORM_SCRIPTS.js` línea ~58, agregar `{ breaks: true }` a
  `marked.parse(pedido)` del preview `#prev-pedido`, y verificar que un texto con un único `\n`
  se muestre en dos líneas en el preview mientras se escribe.
- [x] 1.2 En el mismo archivo, línea ~543, agregar `{ breaks: true }` a
  `marked.parse(hito.TEXTO_HITO)` del globo `contenedor-texto-mensaje`, y verificar que un hito
  existente con `\n` simple en `TEXTO_HITO` se vea con el salto de línea en el chat.
  Es edición directa de un evento ya existente (`FORM_SCRIPTS`), permitido sin pasar por
  `crear_evento_formulario`.
- [x] 1.3 Correr `compilar_y_previsualizar` para `abm/detalleTicket` y confirmar `exitoso: true`
  (obligatorio también al editar el `.js` de un evento ya existente).

## 2. `abm/detalleTicketInterno`

- [x] 2.1 En `eventos/170421176-FORM_SCRIPTS.js` línea ~174, agregar `{ breaks: true }` a
  `marked.parse(pedido)` del preview `#prev-pedido`, misma verificación que 1.1.
- [x] 2.2 En el mismo archivo, línea ~775 (función `construirMensaje`), agregar
  `{ breaks: true }` a `marked.parse(hito.TEXTO_HITO)` del globo `contenedor-texto-mensaje
  markdown-hito`, y verificar en el chat general de hitos con un mensaje de prueba con `\n`
  simple. (Ubicación real en el archivo: línea 872, no 775 — misma función `construirMensaje`.)
- [x] 2.3 En el mismo archivo, línea ~1372 (función `construirCardCotizacionInterna`, usada por
  `renderizarPanelCotizacionesInternas` sobre `#contenedor-cotizaciones-internas`), agregar
  `{ breaks: true }` a `marked.parse(hito.TEXTO_HITO || '')`, y verificar que una cotización
  interna con `\n` simple se vea igual de bien en el panel "Cotizaciones internas" que en el chat
  general (requisito ya existente de `detalle_ticket_interno/panel-cotizaciones-internas`:
  "mismo texto Markdown renderizado"). (Ubicación real: línea 1469.)
- [x] 2.4 Correr `compilar_y_previsualizar` para `abm/detalleTicketInterno` y confirmar
  `exitoso: true`.

## 3. `abm/misTareas`

- [x] 3.1 En `eventos/170421183-FORM_SCRIPTS.js` línea ~2041, agregar `white-space: pre-wrap`
  (inline o clase) al `<span class="small text-dark fw-medium">` que envuelve `item.MENSAJE`, sin
  tocar el resto del bloque. No modificar las líneas ~689/693/696 (`marked.parse(tarea.DESCRIPCION
  || '', { breaks: true })`), que ya están correctas. (Ubicación real: línea 2055.)
- [x] 3.2 Verificar que un comentario de tarea existente con `\n` simple en `MENSAJE` se vea en
  líneas separadas en `#contenedor-mensajes`, y que uno sin saltos de línea se siga viendo igual
  que antes. (Verificación visual definitiva queda cubierta por la confirmación del desarrollador
  en 6.1; `white-space: pre-wrap` no afecta el render de mensajes sin `\n`.)
- [x] 3.3 Correr `compilar_y_previsualizar` para `abm/misTareas` y confirmar `exitoso: true`.
- [x] 3.4 Dejar anotado como hallazgo relacionado (sin corregir en este change, fuera de alcance de
  la tarea 6551): `item.MENSAJE` se inserta sin escapar HTML en ese mismo bloque (línea 2055 de
  `170421183-FORM_SCRIPTS.js`) — no es parte de los criterios de aceptación de esta tarea, que es
  puramente de visualización de saltos de línea. Hallazgo documentado acá, no se abre tarea nueva.

## 4. `abm/pruebaAdjuntos`

- [x] 4.1 En `eventos/170421180-FORM_onLoad.js` línea ~360, función
  `chatPruebaPintarMensajes`, agregar `white-space: pre-wrap` al `<div>` que envuelve
  `$("<div>").text(m.MENSAJE).html()`, conservando el escape de HTML ya existente vía `.text()`.
- [x] 4.2 Verificar que un mensaje de prueba con `\n` simple se vea en líneas separadas en
  `#CHATMSJS`. 6.1 excluye explícitamente `pruebaAdjuntos` de su verificación manual (formulario
  prototipo), pero el desarrollador confirmó explícitamente el change completo en el chat de esta
  sesión (2026-11-02): "te confirmo yo mismo que funciona dejalo como hecho al change".
- [x] 4.3 Correr `compilar_y_previsualizar` para `abm/pruebaAdjuntos` y confirmar `exitoso: true`.

## 5. Testing automatizado (Playwright)

- [x] 5.1 En `playwright/specs/detalleTicket.spec.js` (crear si no existe), agregar un caso que
  cargue un ticket con un hito/mensaje con `\n` simple y verifique que el chat lo renderiza en
  líneas separadas (y que el preview de pedido, si el caso lo permite, también lo haga). Los dos
  spec ya existían; se agregó el describe "saltos de línea simples en Markdown" con casos para
  hito de chat y `#prev-pedido` (verificación por conteo de `<br>`).
- [x] 5.2 En `playwright/specs/detalleTicketInterno.spec.js` (crear si no existe), agregar casos
  equivalentes para el chat general de hitos y para el panel "Cotizaciones internas". Agregado el
  mismo describe, con un tercer caso para `#contenedor-cotizaciones-internas`.
- [x] 5.3 En `playwright/specs/misTareas.spec.js` (crear si no existe), agregar un caso que
  cargue el detalle de una tarea con un comentario con `\n` simple y verifique el salto de línea
  visible en el chat de comentarios. A diferencia de 5.1/5.2 (que verifican `<br>` generado por
  `marked.parse(..., {breaks:true})`), acá se verifica `white-space: pre-wrap` en el `<span>` del
  mensaje (no pasa por `marked`) más el contenido de ambas líneas.

## 6. Verificación manual

- [x] 6.1 Confirmación del desarrollador (captura o descripción explícita de lo visto) de que,
  tras compilar los 3 formularios, un mensaje/hito real con saltos de línea se ve correctamente
  en `abm/detalleTicket`, `abm/detalleTicketInterno` (chat general y panel de cotizaciones
  internas) y `abm/misTareas` — cubre lo que Playwright no pueda ejercitar por depender de datos
  ya cargados en la instancia real. Se omite `abm/pruebaAdjuntos` por ser un formulario
  prototipo sin flujo de negocio real. Confirmado explícitamente por el desarrollador en el chat
  de esta sesión (2026-11-02): "te confirmo yo mismo que funciona dejalo como hecho al change".
