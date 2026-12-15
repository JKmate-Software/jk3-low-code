## 1. detalleTicketInterno (170421176)

- [x] 1.1 En `eventos/170421176-FORM_SCRIPTS.js`, ubicar `construirMensaje` y agregar `z-index`
  explícito al `.dropdown-menu`/`.controles-mensaje` por encima de `.burbuja-chat` (vía CSS del
  formulario). Verificar visualmente que un mensaje de varias líneas ya no tapa el menú de acciones.
- [x] 1.2 Reemplazar los `onclick="responderMensaje(...)"`, `onclick="abrirModalControlesMsj(...)"`
  y `onclick="scrollearAMensaje(...)"` inline de `construirMensaje` por atributos `data-*` (ej.
  `data-cod-mensaje`, `data-texto-hito`) y delegación de eventos jQuery
  (`$(document).on('click', '.selector', ...)`), leyendo los valores con `.data(...)`. Verificar
  que "Responder" abre el bloque de respuesta con el texto/usuario correctos en un mensaje con
  comillas, saltos de línea y `<`/`>`.
- [x] 1.3 Revisar que no quede ningún otro `onclick` inline interpolando `TEXTO_HITO`/`MENSAJE` en
  el mismo bloque de acciones del chat de este formulario.

## 2. detalleTicket (170421168, lado cliente)

- [x] 2.1 Aplicar el mismo fix de `z-index` de la tarea 1.1 en
  `eventos/170421168-FORM_SCRIPTS.js`. Verificar visualmente que un mensaje de varias líneas ya no
  tapa el menú de acciones. (`detalleTicket` no tiene `.dropdown-menu`/`.controles-mensaje`, solo el
  ícono de Responder; el desarrollador confirmó que el mismo tapado ocurre igual — causa real:
  falta de `flex-shrink: 0` en el ícono/menú dentro de la fila junto a `.burbuja-chat`, no solo
  stacking. Ver addendum de Decisión 1 en `design.md`. Se aplicó `flex-shrink: 0` al ícono de
  Responder en ambos formularios, además de `.controles-mensaje` en `detalleTicketInterno`.)
- [x] 2.2 Aplicar el mismo reemplazo de `onclick` inline por `data-*` + delegación de eventos de la
  tarea 1.2 en `eventos/170421168-FORM_SCRIPTS.js`. Verificar que "Responder" funciona en un
  mensaje con comillas, saltos de línea y `<`/`>`.
- [x] 2.3 Revisar que no quede ningún otro `onclick` inline interpolando `TEXTO_HITO`/`MENSAJE` en
  el mismo bloque de acciones del chat de este formulario.

## 3. Compilación

- [x] 3.1 Tras cada tanda de cambios en un formulario (edición de evento `.js` ya existente), correr
  `compilar_y_previsualizar` para ese formulario y esperar `exitoso: true` antes de dar la tarea por
  terminada.

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/`, agregar o actualizar el spec de `abm/detalleTicketInterno` con un
  caso que: abra un ticket cuyo primer mensaje sea largo y contenga comillas/`<`/`>`, haga click en
  "Responder" sobre ese primer mensaje y verifique que el bloque de respuesta se abre con el texto
  correcto; y que el menú de acciones de un mensaje largo quede visible (no tapado) al abrirlo.
  (2 tests agregados en `playwright/specs/detalleTicketInterno.spec.js` - corridos con
  `npm test -- specs/detalleTicketInterno.spec.js`, ambos ✓ PASS. El resto de los 11 fallos de esa
  corrida son preexistentes y no relacionados a este change - vincular tarea, paginación,
  cotización interna, un DOCX con timeout de red.)
- [x] 4.2 Repetir el mismo caso en el spec de `abm/detalleTicket` (lado cliente). (1 test agregado
  en `playwright/specs/detalleTicket.spec.js`, adaptado a que este formulario no tiene
  `.controles-mensaje`/dropdown, solo el ícono de Responder - corrido con
  `npm test -- specs/detalleTicket.spec.js`, ✓ PASS. Los 3 fallos restantes de esa corrida
  -badges de color, comparación entre formularios, timing de adjunto demorado- son preexistentes
  y no relacionados a este change.)

## 5. Verificación manual

- [x] 5.1 Reproducir el caso puntual reportado en la tarea 6401
  (`/abm/detalleTicketInterno?nroTicket=74519` o un ticket equivalente con mensaje inicial largo) y
  confirmar con el desarrollador (captura o descripción explícita) que el menú ya no queda tapado y
  que "Responder" funciona sobre el primer mensaje. (Confirmado explícitamente por el desarrollador
  tras verificación manual.)
