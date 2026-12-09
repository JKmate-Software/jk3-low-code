# Tasks

## 1. Requisitos previos (base local)

- [x] 1.1 **REQUISITO**: aplicar en la base local, desde la GUI de ClienteFlutterMigraciones ("Aplicar a esta
  base"), los scripts 32, 38, 85 y 89 del repositorio central (todos sobre `PROC_PROCESAR_PAGOS_YF`; 85 y 89
  son de las tareas 7099 y 7122). Sin esto no se aplica ningún script de este change.
- [x] 1.2 Comparar `RDB$PROCEDURE_SOURCE` de `PROC_PROCESAR_PAGOS_YF` local con el cuerpo de
  `db-scripts/imputyfacturacion/aplicados/20261204-fl-7122-proc_procesar_pagos_yf.sql` (base del script del
  change). Si difiere, rebasar `pendientes/ap-74758-02-proc_procesar_pagos_yf.sql` sobre la versión vigente.
- [x] 1.3 Correr `JKMT_DONDE_SE_USA('PROC_PROCESAR_PAGOS_YF', NULL, NULL, NULL)` y sumar a `Impact` de
  `proposal.md` cualquier consumidor distinto de `setProcesarPagosYF` / `abm/imputyfacturacion` (riesgo ALTO por
  parámetro nuevo, mitigado por el default).
- [x] 1.4 Leer el código de `PROC_INSERTA_SALDO_A_FAVOR`: confirmar que es seleccionable (`SUSPEND`), que acepta
  `COD_TALONARIO`/`NRO_COMPROBANTE` del movimiento de cobro y qué hace con `MONTO`/`SALDO`; ajustar la llamada
  del script 02 si hace falta.

## 2. Base de datos

- [x] 2.1 Extraer el estado actual de `PROC_PROCESAR_PAGOS_YF` (después de 1.1) a
  `db-scripts/imputyfacturacion/rollback/ap-74758-proc_procesar_pagos_yf-rollback.sql` (`extract_ddl` de
  `jk3-DESARROLLO`).
- [x] 2.2 Script `db-scripts/imputyfacturacion/pendientes/ap-74758-01-ex_saldo_favor_cobro.sql`: excepción
  `EX_SALDO_FAVOR_COBRO`.
- [x] 2.3 Script `db-scripts/imputyfacturacion/pendientes/ap-74758-02-proc_procesar_pagos_yf.sql`:
  `PROC_PROCESAR_PAGOS_YF` con `IMPORTE_SALDO_A_FAVOR` (último parámetro, default 0), validaciones previas,
  validación del total contra Σ `CANCELA` + saldo y registro con `PROC_INSERTA_SALDO_A_FAVOR`.
- [x] 2.4 `agregar_parametro_webservice` en `setProcesarPagosYF` (y `@IMPORTE_SALDO_A_FAVOR` al final de su SSQL con `modificar_webservice`; tipo `Numeric`, el más usado en montos): `IMPORTE_SALDO_A_FAVOR`, con el mismo `TIPO`
  que otro parámetro de monto ya registrado (confirmarlo con `consultar_parametros_webservice` antes de crear).

## 3. Controles del formulario

- [x] 3.1 `crear_control` en `CONTROL_FORM_11055` (panel de totales, junto a `txtPagoCuenta`):
  `TXTIMPORTERECIBIDO`, INPUT TEXT (`COD_TIPO_CONTROL` 1), `CLASE` `jk_Moneda`, etiqueta "Importe recibido",
  `RESPONSIVE` `col-md-3`.
- [x] 3.2 `crear_control` en `CONTROL_FORM_11055`: `TXTSALDOFAVORCOBRO`, STATIC (`COD_TIPO_CONTROL` 6, como `txtPagoCuenta`: la plataforma no tiene propiedad de solo lectura para INPUT TEXT), `CLASE` `jk_Moneda`, solo
  lectura, etiqueta "Saldo a favor", `RESPONSIVE` `col-md-3`.
- [x] 3.3 `compilar_y_previsualizar` (`exitoso: true`) y verificar en frío ambos IDs en `form.json` y `form.html`.

## 4. Lógica (eventos)

- [x] 4.1 En `eventos/1111111704-FORM_SCRIPTS.js`: función `distribuirImporteCuotas(importe, desdeFila)` según
  design.md (Decisión 1): orden por `FECHA_VENCIMIENTO` (nulas al final, desempate por índice), total por cuota
  `CAPITAL + INTERES + CALC_GASTOS + PUNITORIO - DESCUENTO` con `redondearMoneda`, selección con
  `FuncionesGrillas.seleccion` + `addFilaActiva`/`removeFilaActiva` y `refresh` apagado, validaciones de perfil
  y período cerrado antes de repartir, cierre con `cargarTiposCompSemiMostrador`, `FormatearControles(-1)` y
  `SumaTatal`; devuelve el sobrante.
- [x] 4.2 Confirmar en `relaciones_controles` de `skills/esquema-eventos.json` que `change` existe para INPUT
  TEXT y crear con `crear_evento_control` el `change` de `TXTIMPORTERECIBIDO`: con valor > 0, limpiar selección
  y llamar a `distribuirImporteCuotas(importe, null)`; vacío o 0, volver al comportamiento actual (saldo 0).
- [x] 4.3 `validarDatos(row, es_cancela)` (vía `eventos/1111111704-11096-16-CONTROL_GRID_11096_16_CHANGE.js`):
  si `CANCELA` > total de la fila, fijar el total y repartir el excedente desde las cuotas sin tildar con
  vencimiento posterior; el sobrante va a `saldoFavorExcedente`.
- [x] 4.4 `SumaTatal`: calcular el saldo a favor (con importe: importe − `IMPUTYFACT.TOTAL`; sin importe:
  `saldoFavorExcedente`), guardarlo en `IMPUTYFACT.SALDO_FAVOR_COBRO` y escribirlo en `TXTSALDOFAVORCOBRO`.
  `CheckSel_CheckedChanged` (destildado manual) pone `saldoFavorExcedente` en 0.
- [x] 4.5 `validardatos()`: con importe cargado y total a cancelar mayor, `BSAlert` con ambos importes y
  `return false`.
- [x] 4.6 `continuaGrabacionDespuesDeValidacionDescuentos`: `movFondo.Total` y `movFondo.SALDO_HABER` suman
  `IMPUTYFACT.SALDO_FAVOR_COBRO`; en el armado de `dts` de `setProcesarPagosYF`, enviar
  `IMPORTE_SALDO_A_FAVOR` solo si es mayor a 0 (omitido, no `null`).
- [x] 4.7 `eventos/1111111704-111747416-BTNPAGOCUENTA_CLICK.js` y `limpiarPagoCuenta()`: con saldo existente
  seleccionado, deshabilitar y vaciar `TXTIMPORTERECIBIDO` y poner el saldo en 0; al quitarlo, rehabilitar.
  Limpiar ambos controles y `saldoFavorExcedente` en el reset del formulario (onLoad / después de grabar).
- [x] 4.8 Releer en frío cada `.js` modificado contra el original (código completo, sin pérdidas) y
  `compilar_y_previsualizar`.

## 5. Verificación

- [x] 5.1 Contra DESARROLLO con un cliente con cuotas de dos créditos: escenarios de
  `specs/imputyfacturacion/distribucion-importe-cuotas/spec.md` (importe menor, exacto, que no alcanza, cruce
  de créditos por vencimiento, excedente de `CANCELA`, cambio manual, total mayor al importe, sin importe).
- [x] 5.2 Grabar un cobro con saldo a favor (cuotas 850, importe 1000): cuotas imputadas, movimiento por 1000 y
  fila en `SALDOS_A_FAVOR` por 150 con ese `COD_MOVIMIENTO_FONDO` (consulta con `firebird-desarrollo`).
- [x] 5.3 Grabar un cobro sin importe recibido y uno pagado con un saldo a favor existente: mismo resultado que
  antes del cambio.
- [x] 5.4 Testing automatizado (Playwright): `abm/imputyfacturacion` ya está en `playwright/formularios.json`;
  lo cubre el smoke genérico con `npm test -- -g "imputyfacturacion"` (no hay spec puntual que escribir).
- [x] 5.5 Testing con Claude in Chrome: ejercitar en la instancia de DESARROLLO el reparto con el importe y con
  el excedente de `CANCELA`, y verificar `TXTSALDOFAVORCOBRO` y el total del movimiento de fondos.
- [x] 5.6 Verificación manual (con captura, confirmada por el desarrollador): ubicación y formato `jk_Moneda` de
  los dos controles nuevos en el panel de totales.
- [x] 5.7 Ajustes de la verificación (confirmados por el desarrollador el 2026-12-09): `TXTSALDOFAVORCOBRO` nunca
  muestra un saldo negativo (total mayor al importe: 0, la grabación la bloquea `validardatos`) y `BTNBORRARSALDO_CLICK`
  quita el saldo existente elegido (`limpiarPagoCuenta`, oculta sus datos y recalcula), con lo que vuelve a habilitar
  `TXTIMPORTERECIBIDO`. Script 03 de BD: el saldo a favor del cobro se registra contra el movimiento (`CK_SALDOS_A_FAVOR`).
