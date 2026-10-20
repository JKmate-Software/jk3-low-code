# Tasks

## 1. Quitar la obligatoriedad de "Nro registro"

- [x] 1.1 Llamar a `modificar_control` con formId `1002011628`, controlId `100202288` y `propiedades: {"REQUERIDO": 0}`. Verificar que la tool responde OK.
- [x] 1.2 Llamar a `compilar_y_previsualizar` (formulario `1002011628`) y esperar `exitoso: true`. Después, releer en frío `form.json` y buscar `"ID": "asiento"`. Verificar que tiene `"REQUERIDO": 0` y que sigue sin `CAMPO`, y que `fecha`, `concepto` y `codigo_asiento` siguen con `"REQUERIDO": 1`. (`form.html` no marca como obligatorio ningún control simple, así que la verificación se hace sobre `REQUERIDO` en `form.json`.)

## 2. Evitar el error de JS en el alta

- [x] 2.1 En `completarGrillaDetAsientos()` de `eventos/1002011628-FORM_SCRIPTS.js`, agregar `if (!data[i]) continue;` al inicio de los dos loops `for (let i in data)`. Es una edición directa del `.js` de un evento existente.
- [x] 2.2 Llamar a `compilar_y_previsualizar` (1002011628) y esperar `exitoso: true`. Verificar que el guard llega a la página servida: `form.html` no incluye los scripts de eventos (se inyectan al servir `/abm/ingreso_asientos`), así que la verificación es el smoke de 4.1 sin `pageerror`.

## 3. Conservar "Cuentas" ante una validación fallida

- [x] 3.1 En `eventos/1002011628-FORM_ONBEFOREINSERTRECORD.js` y `eventos/1002011628-FORM_ONBEFOREUPDATERECORD.js`, mover el loop que borra `ELIMINAR`/`CUENTA` (junto con `FuncionesGrillas.data("GRILLA_DET_ASIENTOS").filas = data`) después de las validaciones, justo antes de `return true`, con `if (!data[i]) continue;`.
- [x] 3.2 Llamar a `compilar_y_previsualizar` (1002011628) y esperar `exitoso: true`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 El formulario `ingreso_asientos` (1002011628) ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico y no hay spec nuevo que escribir. Correr `npm test -- _smoke.spec.js -g "ingreso_asientos" --project=DESARROLLO`. Se filtra por archivo porque `visualizacion_datos_contratos_ss2.spec.js` rompe la carga de la suite (`loadConfig is not a function`), un problema ajeno a este change. Verificar que pasa sin errores de consola.

## 5. Testing con Claude in Chrome

- [ ] 5.1 Reproducir el caso del ticket #74977 en la instancia DESARROLLO: alta de un asiento balanceado con "Nro registro" vacío. Verificar que no aparece "Debe indicar un valor para Nro registro" y que el asiento se guarda con un `COD_ASIENTO` asignado. Confirmarlo con una consulta a `ASIENTOS` por `firebird-lectura`.
- [ ] 5.2 Abrir el asiento recién creado. Verificar que "Nro registro" muestra su `COD_ASIENTO`, que una modificación se guarda sin el aviso y que guardar con Concepto vacío sigue bloqueado por obligatorio.
- [ ] 5.3 Guardar un asiento desbalanceado, ver el aviso "El asiento no se encuentra balanceado." y verificar que "Cuentas" sigue mostrando la descripción de cada cuenta (no `undefined`). Repetirlo en una modificación.
