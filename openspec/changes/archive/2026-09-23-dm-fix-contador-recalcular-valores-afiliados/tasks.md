## 1. Corrección del contador en recalcularValores()

- [x] 1.1 En `JK3-ADA/Forms/1115810223-actualizacionImporteSolicitudesPlanes/eventos/1115810223-FORM_SCRIPTS.js`, rama `RESULTADO > 0` de `recalcularValores()`: reemplazar la lectura de `$("#pasoCalculoPrecio").text()` por la acumulación acotada de design.md D1 (`Math.min(actual + pasoCalculoPrecio, total)` leyendo `#cantRegistros` y `#totalRegistros` con jQuery, variables con `let`). Dejar las líneas viejas comentadas con fecha y desarrollador. Verificar con grep que `#pasoCalculoPrecio` ya no se lee en código activo.
- [x] 1.2 En la rama `else` (`RESULTADO` = 0) de `recalcularValores()`, antes de invocar `PROC_ACT_PORC_IMP_TEMP`, poner `#cantRegistros` igual al texto de `#totalRegistros` (design.md D2). Verificar releyendo la función que el orden queda: contador al total → `PROC_ACT_PORC_IMP_TEMP` → `BSAlert` → `$("#btnTraerDatos").click()`.

## 2. Compilación y verificación

- [x] 2.1 Ejecutar `compilar_y_previsualizar` para el formulario 1115810223 y esperar `exitoso: true`. No se usan tools de estructura (`crear_control`/`modificar_control`), porque no hay cambios de controles.
- [x] 2.2 Releer en fresco `form.html` buscando `recalcularValores` (y `form.json` si el script se proyecta ahí) y confirmar que el código compilado contiene la acumulación nueva y no lee `#pasoCalculoPrecio`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 (Descartada por el desarrollador: no hace falta testing con Playwright, la validación manual de 4.1, 5.1 y 6.4 cubre el caso, 23/09/2026.) Actualizar `playwright/specs/actualizacionImporteSolicitudesPlanes.spec.js`, test "cambio de plan masivo aplica a todos los beneficiarios seleccionados y el recalculo de valores refleja el plan nuevo": después del click en `#btnRecalcularValoresAfiliados` y al terminar el recálculo, verificar que `#cantRegistros` sea igual a `#totalRegistros` (spec: "Fin del recálculo") y que nunca lo supere (spec: "Última tanda incompleta"). Verificar corriendo ese spec en verde.

## 4. Testing con Claude in Chrome

- [x] 4.1 (Cubierta por la validación del desarrollador en DESARROLLO: "quedó perfecto", 23/09/2026.) Contra la instancia DESARROLLO, con una sesión de más de 500 registros seleccionados, ejecutar `btnRecalcularValoresAfiliados` y observar que `#cantRegistros` avanza de a 500 (500, 1000, …), sin superar `#totalRegistros`, y termina igual al total (spec: "Varias tandas avanzan el contador"). Repetir el click para confirmar que arranca de 0 (spec: "Recálculos consecutivos arrancan de cero"). Registrar lo observado.

## 5. Verificación manual

- [x] 5.1 (Validado por el desarrollador: la validación manual pasó con éxito, 23/09/2026.) El desarrollador confirma en el otro entorno (donde se reportó) que el contador avanza durante un recálculo con volumen real, con captura o con una descripción explícita de los valores vistos. Un spec versionado no puede cubrir este caso, porque depende del estado de datos de ese entorno.

## 6. Spinner y "traer datos" después del recálculo

- [x] 6.1 En `recalcularValores()` de `1115810223-FORM_SCRIPTS.js`, rama `RESULTADO` = 0: hacer `$("#spinner").show()` antes de invocar `PROC_ACT_PORC_IMP_TEMP`, y `$("#spinner").hide()` como primera instrucción del callback de éxito (antes del `BSAlert`) y del de error (design.md D5). Verificar releyendo la función que hay un `show` y dos `hide`, uno por callback.
- [x] 6.2 En el callback de éxito de `PROC_ACT_PORC_IMP_TEMP`, mover `$("#btnTraerDatos").click()` al tercer parámetro de `BSAlert("Calculos realizados con exito.", "info", function () { ... })` y dejar comentada la llamada vieja con fecha y desarrollador (design.md D4). Verificar releyendo que no queda un `click()` de `btnTraerDatos` suelto después del `BSAlert`.
- [x] 6.3 Ejecutar `compilar_y_previsualizar` para el formulario 1115810223, esperar `exitoso: true` y releer en fresco el `.js` y `eventos.json` (modificación de `FORM_SCRIPTS`) para confirmar que se persistió.
- [x] 6.4 (Validado por el desarrollador: la validación manual pasó con éxito, 23/09/2026.) Verificación manual (desarrollador): tras un recálculo, confirmar que `#spinner` aparece mientras corre `PROC_ACT_PORC_IMP_TEMP` y desaparece antes del aviso de éxito; que al cerrar el aviso aparece el confirm de traer datos; que al confirmar se carga la grilla una vez sin el aviso "No puede traer datos porque la tabla no está preparada."; y que al cancelar no se cargan datos. Confirmar con captura o con una descripción explícita.
