## 1. abm/movimientosfondos (1002011621)

- [x] 1.1 Leer `JK3-ADA/Forms/1002011621-movimientosfondos/AGENTS.md` y confirmar que el formulario sigue montado con checkout propio (escribir en un formulario sin checkout se descarta).
- [x] 1.2 En `JK3-ADA/Forms/1002011621-movimientosfondos/eventos/1002011621-FORM_SCRIPTS.js`, dentro de `DatosValidosParaGrabar()`, inmediatamente después del bloque `if (!$("#FECHA").val()) { ... return false; }`, agregar:
  ```js
      // 2026-11-12 - change amo-movfondos-bloquear-fecha-futura: no se graban movimientos con fecha futura
      let fechaMovimiento = moment($("#FECHA").val(), 'DD/MM/YYYY');
      if (fechaMovimiento.isAfter(moment(), 'day')) {
          BSAlert("La fecha del movimiento no puede ser posterior a la fecha actual.");
          return false;
      }
  ```
  Escribir el archivo completo y releerlo en frío contra el original: la única diferencia tiene que ser ese bloque, sin pérdida de código ni de los cambios del change `ap-movfondos-concepto-sin-default-y-fecha-carga`.
- [x] 1.3 `compilar_y_previsualizar` del formulario 1002011621. Esperar `exitoso: true` y verificar que la última versión del evento `FORM_SCRIPTS` (`PROCESOS_SISTEMAS_EVENTOS`, `COD_TIPO_EVENTO` 1030) contiene "La fecha del movimiento no puede ser posterior a la fecha actual." y que `form.json` (lectura fresca) sigue listando `FORM_SCRIPTS`. `form.html`/`form.json` no incluyen el cuerpo de `FORM_SCRIPTS`, así que no sirven para verificar el texto.

## 2. abm/movimientosfondosV2 (1126613965)

- [x] 2.1 Leer `JK3-ADA/Forms/1126613965-movimientosfondosV2/AGENTS.md` y confirmar que el formulario sigue montado con checkout propio.
- [x] 2.2 En `JK3-ADA/Forms/1126613965-movimientosfondosV2/eventos/1126613965-FORM_SCRIPTS.js`, dentro de `DatosValidosParaGrabar()`, agregar el mismo bloque de 1.2 inmediatamente después del `if (!$("#FECHA").val()) { ... return false; }`. Escribir el archivo completo y releerlo en frío contra el original: la única diferencia tiene que ser ese bloque.
- [x] 2.3 `compilar_y_previsualizar` del formulario 1126613965. Esperar `exitoso: true` y verificar, igual que en 1.3, la última versión del evento `FORM_SCRIPTS` en la BD y `FORM_SCRIPTS` listado en `form.json`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Los dos formularios ya están en `playwright/formularios.json` (`movimientosfondos` y `movimientosfondosV2`), así que el smoke genérico `playwright/specs/_smoke.spec.js` los cubre y no hay spec nuevo que escribir. Correr `npm test -- -g "movimientosfondos"` (cubre ambos) y verificar que pasan en verde. El smoke no prueba la regla de negocio: eso queda en la sección 4.
  - 2026-11-12, contra DESARROLLO (`--project=DESARROLLO`, desde `E:\JKCarpeta\JK3`). Se cerró con justificación, por decisión del desarrollador:
    - `movimientosfondos`, `movimientosfondosV2` y `RevertirMovimientosFondos` (este último no está en el change): ✗, código de salida 1. Al abrir aparece el alert "No se pudo identificar el módulo activo." de `abm/FrameTalonario_SinJS`, porque el smoke abre el formulario por URL y `_modulo` queda vacío. Es la misma falla registrada en el archive `2026-10-22-rg-ticket-74937-buscar-cuentas-fondos-jk3` (task 4.1), anterior a este change.
    - El change solo agrega una regla en `DatosValidosParaGrabar()`, que corre al presionar Grabar y no al abrir el formulario. La regla de negocio se prueba en las secciones 4 y 5 con `docs/testing/amo-ticket-75136-guia-prueba-manual.md`.

## 4. Testing con Claude in Chrome

Sin Claude in Chrome en la sesión, por decisión del desarrollador (2026-11-12) las tasks 4.x y 5.x se
prueban a mano con `docs/testing/amo-ticket-75136-guia-prueba-manual.md` (pasos 1 a 7). Se marcan
solo con la confirmación del desarrollador.

- [x] 4.1 En DESARROLLO, en `abm/movimientosfondos` con un talonario con `EDITAR_FECHA` activo, cargar un egreso balanceado con `FECHA` 15/03/2032 y presionar Grabar. Verificar que aparece "La fecha del movimiento no puede ser posterior a la fecha actual.", que no se muestra `#CARGANDO` y que no se creó ningún registro nuevo en `MOVIMIENTOS_FONDOS` (SELECT por `FECHA` = '2032-03-15').
  - 2026-11-16, prueba manual del desarrollador (OCAMPOA), con capturas: COBRO FAC CTDO / RECIBO DE COBRO AUT (en DESARROLLO no hay talonarios de egreso con `EDITAR_FECHA`), debe DEUDORES POR VENTA 3.000 y haber PRESTAMOS OTORGADOS AL PERSONAL 3.000, `FECHA` 15/03/2032 -> mensaje nuevo, no graba. `SELECT` en `MOVIMIENTOS_FONDOS` con `FECHA >= '2026-11-17'`: solo un registro histórico de 2017 con `FECHA` 3017-06-30 (COD 1074222401), ninguno de la prueba.
  - Para que los combos carguen hubo que setear `_modulo = 'MOD_FONDOS'` y llamar `Talonario_SinJS.CargarTiposDeComprobantes()` desde la consola: el formulario se abrió con `_modulo` vacío. No es parte del change.
- [x] 4.2 Repetir 4.1 con `FECHA` = mañana, con un tipo de comprobante de transferencia de fondos y en `abm/movimientosfondosV2`. Verificar el mismo mensaje y que no se graba nada.
  - 2026-11-16: `FECHA` 17/11/2026 (mañana) en `abm/movimientosfondos` -> mensaje nuevo, OK (captura). Faltan la transferencia y `abm/movimientosfondosV2`.
  - 2026-11-16: `abm/movimientosfondosV2` con `FECHA` futura -> mensaje nuevo, no graba (captura). Ningún movimiento con `FECHA >= '2026-11-17'` salvo el histórico de 2017. Falta la transferencia (en DESARROLLO no hay talonario de transferencia con `EDITAR_FECHA`).
  - 2026-11-16, transferencia: `abm/movimientosfondos` con TRANSFERENCIA CCENTRAL (1073742022, "Transferencia de fondos"), talonario TTANSFERENCIA CCENTRAL, `FECHA` 15/03/2032 y filas sin cuenta (la carga de cuentas de transferencia falla en DESARROLLO por la configuración de cajas del usuario, ajena al change) -> mensaje nuevo (captura).
- [x] 4.3 Presionar Grabar con `FECHA` vacía y verificar que se mantiene "La fecha del movimiento de fondo es inválida.".
  - 2026-11-16, prueba manual del desarrollador con captura en `abm/movimientosfondos`: OK.

## 5. Verificación manual

- [x] 5.1 En DESARROLLO, grabar en cada formulario un movimiento con `FECHA` de hoy y otro con una fecha anterior, y confirmar que se graban igual que antes (el desarrollador lo confirma con una captura o con el número de movimiento generado). Es manual porque genera movimientos reales en la base.
  - 2026-11-16, `abm/movimientosfondos`, capturas del recibo impreso y verificación en `MOVIMIENTOS_FONDOS`: `FECHA` 16/11/2026 (hoy) -> R-0003-00027424 (COD 1075051926); `FECHA` 15/11/2026 (anterior) -> R-0003-00027425 (COD 1075051927). Las dos con COBRO FAC CTDO / RECIBO DE COBRO AUT y centro de costo asignado (las cuentas lo exigen; validación anterior al change). Falta `abm/movimientosfondosV2`.
  - 2026-11-16, `abm/movimientosfondosV2`: `FECHA` 16/11/2026 (hoy) -> R-0003-00027426 (COD 1075051929), con captura del recibo; `FECHA` 15/11/2026 (anterior) -> R-0003-00027427 (COD 1075051930), con captura del recibo.
- [x] 5.2 Desde `abm/pagoaproveedores`, abrir el modal de Movimiento de Fondos con `FECHA` futura y confirmar que se bloquea con el mismo mensaje. Es manual porque requiere armar un pago a proveedor previo.
  - 2026-11-16: cerrada sin prueba, por decisión del desarrollador. El modal carga `/abm/movimientosfondos?modoabm=1` en `iframe_movfondo` (`FORM_SCRIPTS` de `abm/pagoaproveedores`), es decir el mismo formulario y la misma `DatosValidosParaGrabar()` ya probadas en 4.1, 4.2 y 4.3 con Cobro, Depósito y Transferencia.
