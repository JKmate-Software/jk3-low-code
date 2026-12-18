## 1. Preparación

- [x] 1.1 Tomar el formulario `100384960` (`abm/sac`) con `jkmate-form-checkout` (`buscar_formulario_vcs`
  + `tomar_formulario_vcs`, con ok del desarrollador). Verificar que existe
  `JK3-ADA/Forms/100384960-sac/AGENTS.md` y leerlo antes de seguir.
- [x] 1.2 Guardar una copia de `eventos/100384960-FORM_SCRIPTS.js` en el scratchpad para la relectura en
  frío, y ubicar las dos declaraciones de `verAdj` (vacía y vigente).

## 2. Implementación: apertura del modal (enviado a la central el 2026-12-17)

- [x] 2.1 En la `verAdj(RUTA, RUTA_REAL)` vigente, según `design.md`: validar la ruta antes de usarla
  (`BSAlert("El adjunto no tiene un archivo asociado.")` y salir si está vacía; usar `RUTA_REAL` si solo
  falta `RUTA`) y cambiar `$("#modAdj").modal(true)` por `$("#modAdj").modal('show')`. Comentar la
  `verAdj(RUTA)` vacía con fecha y referencia al change. Verificar con un diff contra la copia del
  original que solo cambian esos dos bloques.
- [x] 2.2 Llamar a `compilar_y_previsualizar` (formulario `100384960`) y esperar `exitoso: true`.
  Releer en frío el `.js` y buscar `verAdj` y `modal('show')` para confirmar que el código quedó
  persistido.

## 3. Implementación: vista previa y botones del modal

- [x] 3.1 Volver a tomar `100384960` con `tomar_formulario_vcs` (solicitud aprobada, ok ya dado) y
  verificar que `eventos/100384960-FORM_SCRIPTS.js` trae el arreglo de la sección 2
  (`modal('show')`, `rutaAdjuntoVacia`). Guardar una copia nueva en el scratchpad.
- [x] 3.2 `modificar_control` sobre el HTMLBOX `CONTROL_FORM_10008235` con el `TEXTO` completo de
  `design.md` (decisión 5): `#lblNomArMod`, `#imgPrev`, `#ifrPrev` y `#lblSinPrev`.
- [x] 3.3 `crear_control` del BUTTON `btnVerPes` (tipo 25, título "Ver en pestaña nueva",
  `RESPONSIVE` `col-md-4`) dentro de `modAdj` (10038233), después de `btnDesc`.
- [x] 3.4 En `FORM_SCRIPTS.js`: `verAdj` arma `urlAdjuntoActual`, limpia y elige la vista previa
  (decisión 6) y arma el `onclick` de `btnVerPes` y `btnDesc`; declarar `abrirAdjuntoPestana()` y
  `descargarAdjunto()` (decisión 7). Verificar con un diff contra la copia de 3.1 que solo cambian
  esos bloques, y con `node --check` que la sintaxis es válida.
- [x] 3.5 `compilar_y_previsualizar` (`exitoso: true`) y relectura en frío: en `form.json`, `btnVerPes`
  con padre `modAdj` y el `TEXTO` nuevo de `CONTROL_FORM_10008235`; en `form.html`, `id="btnVerPes"`,
  `id="ifrPrev"` e `id="lblSinPrev"` dentro de `modAdj`; en el `.js`, las funciones nuevas.

## 3b. Ajuste tras la prueba en el cliente: botones arriba y sin ruta

- [x] 3.6 Volver a tomar `100384960` (con ok del desarrollador) y guardar una copia de
  `eventos/100384960-FORM_SCRIPTS.js` en el scratchpad.
- [x] 3.7 `modificar_control` sobre `CONTROL_FORM_10008235` con el `TEXTO` sin `#lblNomArMod` y con el
  `<iframe>` en `60vh`; `modificar_control` de `ORDEN`: `btnDesc` 1, `btnVerPes` 2,
  `CONTROL_FORM_10008235` 3 (decisión 9).
- [x] 3.8 En `verAdj`, comentar `$("#lblNomArMod").text(RUTA);` con fecha y change. Diff contra la copia
  de 3.6 (solo esa línea) y `node --check`.
- [x] 3.9 `compilar_y_previsualizar` (`exitoso: true`) y relectura en frío: en `form.json`, el `ORDEN` de
  los tres controles de `modAdj` y el `TEXTO` sin `lblNomArMod`; en `form.html`, `btnDesc` y
  `btnVerPes` antes de `ifrPrev` dentro de `modAdj`.

## 3c. Botones debajo de la vista previa

- [x] 3.10 Volver a tomar `100384960` (con ok del desarrollador). `modificar_control` de `ORDEN`:
  `CONTROL_FORM_10008235` 1, `btnDesc` 2, `btnVerPes` 3 (decisión 10).
- [x] 3.11 `compilar_y_previsualizar` (`exitoso: true`) y relectura en frío: en `form.json`, el `ORDEN`
  de los tres controles; en `form.html`, `ifrPrev` antes de `btnDesc` y `btnVerPes` dentro de `modAdj`.
- [x] 3.12 Smoke de 4.1 y envío con `enviar_formulario_vcs` (con ok del desarrollador); verificar con
  `buscar_formulario_vcs` que quedó liberado.

## 4. Testing automatizado (Playwright)

- [x] 4.1 `sac` ya está en `playwright/formularios.json`: correr el smoke genérico con
  `npm test -- specs/_smoke.spec.js -g "100384960" --project=DESARROLLO` (desde `playwright/`, sin
  `npm install` ahí; filtrar solo con `-g` falla al cargar specs ajenos) y verificar que pasa. Es
  smoke: confirma que el formulario abre, no que "Ver" funcione.

## 5. Envío

- [x] 5.1 Enviar `100384960` con `enviar_formulario_vcs` (con ok del desarrollador, citando el ticket
  75773 y el change) y verificar con `buscar_formulario_vcs` que quedó liberado.

- [x] 5.2 Después de la sección 3b, volver a correr el smoke de 4.1 y enviar `100384960` con
  `enviar_formulario_vcs` (con ok del desarrollador); verificar con `buscar_formulario_vcs` que quedó
  liberado.

## 6. Testing con Claude in Chrome

- [x] 6.1 En el SAC de DESARROLLO (Bootstrap 4), con una gestión con adjuntos, hacer clic en "Ver" en
  `gridAdjPen`, `gridAdjHis`, `gridAdjMisPen` y `gridAdjMisIng`, y en un adjunto con `RUTA` NULL.
  Verificar el modal, la vista previa, los dos botones, el `BSAlert` y la consola sin errores.

## 7. Verificación manual

- [x] 7.1 Con el formulario desplegado en Campos de Paz (Bootstrap 5), en el trámite 336 (archivo
  `72C266ECEF4A107841A38E9D7BD1B92E.jpeg`): "Ver" abre el modal con la imagen; "Ver en pestaña nueva"
  la abre en otra pestaña; "Descargar" la descarga (o la abre, si el origen es otro: anotarlo); el
  modal se cierra con la X. Con un PDF: se ve en el modal, los botones se ven debajo de la vista previa y
  no aparece la ruta del archivo. Confirmación del
  desarrollador con captura.
