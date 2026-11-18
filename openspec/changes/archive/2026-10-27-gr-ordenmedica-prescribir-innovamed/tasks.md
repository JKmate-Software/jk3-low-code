## 1. Webservice

- [x] 1.1 Crear y linkear el webservice `PROC_GET_PRACTICAS_INNOVAMED` al formulario 1000010195 con `crear_webservice_desde_procedure` (el SP ya existe; no hay script de BD). Verificar con `listar_webservices_del_formulario` y revisar con `consultar_parametros_webservice` el nombre real del parámetro de entrada (`COD_PRACTICA_MEDICA`).

## 2. Estructura del formulario

- [x] 2.1 Crear el botón `BPRESCRIBIR` (BUTTON, `COD_TIPO_CONTROL` 25) dentro de `ACCIONESORDEN` con `crear_control`: título "Prescribir en Innovamed", `RESPONSIVE` `col-md-3`. Si no queda entre `BVER` y `BELIMINAR`, ubicarlo con `mover_control`.
  Resultado (2026-10-26): control 170811247. `mover_control` con anterior = `BVER` lo dejó primero; se movió `BVER` al primer lugar y quedó `BVER`, `BPRESCRIBIR`, `BELIMINAR`, `BVOLVER`.
- [x] 2.2 Crear el evento click de `BPRESCRIBIR` con `crear_evento_control` (confirmar antes en `skills/esquema-eventos.json` que `click` aplica a BUTTON). Cuerpo: solo `prescribirInnovamed();`.
- [x] 2.3 `compilar_y_previsualizar` y verificación en frío: `BPRESCRIBIR` en `form.json` dentro de `ACCIONESORDEN` y como `<button id="BPRESCRIBIR">` en `form.html`.

## 3. Lógica en FORM_SCRIPTS.js

- [x] 3.1 En `eventos/1000010195-FORM_SCRIPTS.js` agregar la variable `_orden_prescripta` y las funciones `prescribirInnovamed()`, `mostrarModalPracticas(lista)`, `verificarPrescripcion()` y `aplicarEstadoPrescripta(prescripta)` según design.md (jQuery, `let`, errores siempre con `BSAlert`).
- [x] 3.2 Ajustar `verificarOrden()`: orden nueva -> ocultar `BPRESCRIBIR`; orden existente -> mostrarlo y llamar a `verificarPrescripcion()`.
- [x] 3.3 Ajustar `getDetOrdenesMedicas()` para no armar el link de eliminar en `OPERACIONES` cuando `_orden_prescripta` es true.
- [x] 3.4 Releer el `.js` completo en frío contra la versión anterior para confirmar que no se perdió código (el VFS no avisa).
  Resultado (2026-10-26): 638 -> 759 líneas; siguen todas las funciones anteriores (`verificarOrden` ... `limpiarPracticaElegida`) y se suman las 4 nuevas. `node --check` sin errores.
- [x] 3.5 `compilar_y_previsualizar` y confirmar en `form.html` que aparecen las funciones nuevas.
  Resultado (2026-10-26): compilación OK. `form.html` no incluye el código de `FORM_SCRIPTS` (tampoco las funciones viejas), así que se verificó en la base: `PROCESOS_SISTEMAS_EVENTOS` del proceso 1000010195, `COD_TIPO_EVENTO` 1030, versión `COD_MODIFICACION` 31, contiene `aplicarEstadoPrescripta`, `verificarPrescripcion();` y `buscarPracticas`. Los ids `CONTROL_FORM_10001663` y `CONTROL_FORM_11208987` existen en `form.html`.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): `ordenmedica` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico (`npm test -- -g "ordenmedica"`): el formulario carga sin errores de JS. No hay spec propio que escribir; el flujo con Innovamed depende de un servicio externo.
  Resultado (2026-10-26): FALLA. `npm test -- -g "ordenmedica"` (proyecto AREVALO, exit 1): no se pudo desplegar `COD_TIPO_ORDEN_MEDICA_JKSEARCH` porque `<iframe id="iframe-global" src="http://localhost:5031/abm/ordenmedica">` intercepta los clicks. Es el primer combo de la cabecera, en el camino de orden nueva, que este change no toca salvo ocultar `BPRESCRIBIR`. Falta confirmar si falla también sin el change.
  Confirmado por el desarrollador (2026-10-27): probado.
- [x] 4.2 Verificación manual (requiere confirmación del desarrollador, con captura o descripción de lo visto):
  Confirmado por el desarrollador (2026-10-27): probado.
  - orden nueva: `BPRESCRIBIR` no se ve;
  - orden guardada sin renglones: click -> aviso, sin filas nuevas en `LOG_PRACTICA_INNOVAMED`;
  - orden guardada con renglones: click -> modal con los PDF, filas en `PRACTICAS_INNOVAMED` y orden bloqueada;
  - reabrir esa orden: sin `BGENERAR`/`BAGREGAR`/`BELIMINAR`, sin íconos de eliminar, botón "Ver prácticas" que muestra los mismos PDF sin filas nuevas;
  - un error de Innovamed se muestra con `BSAlert` y la orden sigue editable.
