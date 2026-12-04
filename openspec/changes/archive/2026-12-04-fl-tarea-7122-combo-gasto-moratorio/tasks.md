# Tasks

## 1. Base de datos (DESARROLLO)

- [x] 1.1 Respaldar la versión actual de `PROC_PROCESAR_PAGOS_YF` en `db-scripts/imputyfacturacion/rollback/fl-7122-proc_procesar_pagos_yf-rollback.sql` con `extract_ddl` de `jk3-PLENITEST`. Verificar: el cuerpo del respaldo coincide con `RDB$PROCEDURE_SOURCE` (47730 caracteres) y contiene la validación de la #7099 ("falta la categoria de gasto de moratorio").
- [x] 1.2 Crear `PROC_GET_GASTOS_X_CAT_GASTO` -> `db-scripts/imputyfacturacion/pendientes/fl-7122-proc_get_gastos_x_cat_gasto.sql`. Verificar: `SELECT * FROM PROC_GET_GASTOS_X_CAT_GASTO(2)` devuelve el gasto 2 "INTERESES DE MORA" y `(3)` no devuelve filas.
- [x] 1.3 `PROC_PROCESAR_PAGOS_YF`: rechazo de `COD_GASTO` inexistente con punitorio, misma firma -> `db-scripts/imputyfacturacion/pendientes/fl-7122-proc_procesar_pagos_yf.sql`. Verificar: `RDB$PROCEDURE_SOURCE` contiene "El gasto de moratorio elegido" y la cantidad de parámetros de entrada/salida no cambió.

## 2. Webservice

- [x] 2.1 Dar de alta el webservice `PROC_GET_GASTOS_X_CAT_GASTO` con `crear_webservice_desde_procedure` (linkea a 1111111704). Verificar con `consultar_parametros_webservice` que el parámetro registrado es `P_COD_CAT_GASTO` y que figura en `dependencias/dependencias.json`.

## 3. Formulario `abm/imputyfacturacion` (1111111704)

- [x] 3.1 Crear el control `SelectGastoPun` con `crear_control`: SELECT (`COD_TIPO_CONTROL` 15), `TITULO` "Gasto Moratorio", padre 11050, `RESPONSIVE` `col-md-2`, a continuación de `SelectCatClientePun`; reordenar `ORDEN` del contenedor 11050 con `mover_control`/`modificar_control` para que quede inmediatamente después de `SelectCatClientePun` sin ORDEN repetidos. Verificar en `form.json` tras compilar.
- [x] 3.2 `eventos/1111111704-FORM_SCRIPTS.js` (código completo, releído en frío contra el original): función nueva `cargarGastosMoratorio()` (vacía `SelectGastoPun`, llama a `PROC_GET_GASTOS_X_CAT_GASTO` con `P_COD_CAT_GASTO` = `SelectCatClientePun`, `CargarDdl` con `COD_GASTO`/`DESCRIPCION`, autoselección si hay uno, `callbackError` con `BSAlert`); `CargarGastos()` la llama al final y oculta también `SelectGastoPun` con `usaInteresProrrateado == 1`. Verificar: no se perdió código (diff solo con las líneas agregadas/cambiadas).
- [x] 3.3 Mismo archivo: validación con punitorio (`:2498`) para categoría faltante, categoría sin gastos y gasto sin elegir (mensajes de design.md, Decisión 4, foco en el control); `COD_GASTO = $("#SelectGastoPun").val()` en la validación (`:2533`) y en el proceso (`:2703`). Verificar con diff que solo cambian esas partes.
- [x] 3.4 Crear el evento `change` (tipo 17, permitido para `COD_TIPO_CONTROL` 15 en `skills/esquema-eventos.json`) de `SelectCatClientePun` con `crear_evento_control`, que llame a `cargarGastosMoratorio()`.
- [x] 3.5 `eventos/1111111704-FORM_ONLOAD.js`: ocultar también `SelectGastoPun` con interés prorrateado (junto a `SelectCatClientePun`, línea 20). Verificar con diff.
- [x] 3.6 `compilar_y_previsualizar(1111111704)` con `exitoso: true`; releer en frío `form.json` (`SelectGastoPun` con tipo 15, padre 11050, ORDEN correcto) y `form.html` (`<select` con `id="SelectGastoPun"`), y que el evento `change` de `SelectCatClientePun` esté en `eventos/`.

## 4. Pruebas en DESARROLLO

- [x] 4.1 Datos de prueba en `db-scripts/imputyfacturacion/datos-prueba/fl-7122-gasto-codigo-distinto.sql`: un gasto de moratorio con código distinto de su categoría (p. ej. categoría 2 con un segundo gasto) y una categoría del perfil de prueba sin gastos. Verificar: `PROC_GET_GASTOS_X_CAT_GASTO` devuelve lo esperado para cada categoría.
- [x] 4.2 Cobro de una cuota sin factura con punitorio eligiendo un gasto con código distinto de la categoría: la factura lleva la línea de `DET_COMPROBANTES_GASTOS` con ese `COD_GASTO` y la cuota queda con `PUNITORIO`. Verificar con `SELECT` sobre `DET_COMPROBANTES_GASTOS` y `CUOTAS_PERIODICAS`.
- [x] 4.3 Cascada: perfil con categoría `POR_DEFECTO` de un solo gasto -> ambos combos quedan seleccionados solos; categoría con dos gastos -> el combo de gastos queda vacío y pide elegir; cambio de categoría recarga los gastos.
- [x] 4.4 Validaciones del formulario con punitorio: categoría sin gastos y gasto sin elegir muestran su aviso y no llaman a `PROC_VALIDAR_PROCESAR_PAGOS_YF` (sin request en la red); cobro sin punitorio no exige gasto.
- [x] 4.5 `PROC_PROCESAR_PAGOS_YF` con `COD_GASTO` inexistente y punitorio (llamada directa con una transacción semi armada): `RESULTADO` 0, `ERROR` "El gasto de moratorio elegido..." y nada grabado (sin movimiento de fondos ni comprobantes nuevos). Sin punitorio, el mismo `COD_GASTO` no frena el cobro.
- [x] 4.6 ~~(Fuera de alcance por decisión del desarrollador, 2026-12-04: el flujo con nota de débito no lo toca este change.)~~ Sin regresión: cobro de una cuota con factura previa y punitorio (nota de débito) con un gasto válido, igual que antes.

## 5. Despliegue en Organización Martínez

- [x] 5.1 Armar en `docs/despliegues/organizacion-martinez/` el paquete `fl-7122-*`: verificación previa (solo `SELECT`: por perfil, cada categoría de `DET_PERFIL_CAT_GASTOS` con su cantidad de gastos, que debe ser al menos 1; firma de `PROC_PROCESAR_PAGOS_YF` igual a la de DESARROLLO; que el cliente tenga la versión de la #7099), los dos SP en orden (`PROC_GET_GASTOS_X_CAT_GASTO`, `PROC_PROCESAR_PAGOS_YF`), alta del webservice y del formulario, rollback y README con los pasos. Verificar: el README cita la regresión de la #7099 y la verificación previa incluye el control de gastos por categoría.

## 6. Testing automatizado (Playwright)

- [x] 6.1 `abm/imputyfacturacion` ya está en `playwright/formularios.json`: correr el smoke genérico con `npm test -- -g "imputyfacturacion"` (toolchain aparte, nunca `npm install` dentro de `playwright/`) y verificar que pasa con el control nuevo.

## 7. Testing con Claude in Chrome

- [x] 7.1 En el entorno web de PLENITEST, recorrer la cascada (perfil -> categoría -> gasto) y un cobro con punitorio con un gasto de código distinto de la categoría, capturando el request de `setProcesarPagosYF` para confirmar que `COD_GASTO` lleva el gasto elegido (es lo que no se verificó en la #7099). (2026-12-04: el request se ve sin cuerpo en la herramienta; se confirmó por lo grabado: M-0012-00421699 con `COD_GASTO` 9001, distinto de la categoría 2, y el 99999 inyectado rechazado por YF con su mensaje.)

## Workflow follow-up

- Enviar el formulario 1111111704 a la central al terminar (`jkmate-form-checkout`, lo ofrece `jkmate-archive`).
- Aplicar el paquete en Martínez a mano y confirmar con un cobro real con punitorio.
