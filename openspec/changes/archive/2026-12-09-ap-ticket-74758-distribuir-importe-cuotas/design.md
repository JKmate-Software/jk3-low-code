# Design

## Context

- **Delphi** (referencia del pedido): `moduloventas\UFacturacionMostrador.pas`,
  `TFormFacturacionMostrador.GrillaCuotasCellValidate` (columna `colcancela`) + `DistribuirResto`. Si
  `CANCELA` > total de la fila, deja el total, tilda las filas siguientes en orden de grilla
  (`GrillaCuotasCheckBoxClick`) asignando total o resto, y si sobra rechaza la celda (dejando tildadas las
  filas ya tocadas). No filtra por crédito (lee `cod_credito` y no lo usa). Se reutiliza la idea del resto que
  baja fila por fila; no el orden de grilla ni el rechazo del sobrante. El pago a cuenta de Delphi
  (`EtiAcuenta`, `moduloventas\UFacturacionFondos.pas`) suma al total de fondos y agrega la línea
  "Pago a Cuenta." al comprobante.
- **Web hoy** (`eventos/1111111704-FORM_SCRIPTS.js`): `CheckSel_CheckedChanged` tilda las cuotas anteriores
  del mismo `CODIGO` con su total y destilda las posteriores; `SeleccionarPago` hace lo mismo sin filtrar por
  `CODIGO`; `validarDatos(row, 1)` (evento `change` de `CANCELA`) solo copia el valor a la fila; `SumaTatal`
  suma `CANCELA` de las seleccionadas en `IMPUTYFACT.TOTAL`. `continuaGrabacionDespuesDeValidacionDescuentos`
  abre el movimiento con `SALDO_HABER = IMPUTYFACT.TOTAL`. `BtnPagoCuenta` / `txtPagoCuenta` /
  `COD_SALDO_A_FAVOR` son para **usar** un saldo existente.
- **SP**: `PROC_PROCESAR_PAGOS_YF` (versión vigente en el repo:
  `db-scripts/imputyfacturacion/aplicados/20261204-fl-7122-proc_procesar_pagos_yf.sql`, 24 parámetros)
  valida Debe = Haber = Σ `CANCELA` antes de escribir (change `apt-movfondos-total-exacto`) y graba el
  movimiento con `PROC_GRABAR_MOV_FONDOS_JK3`. `PROC_INSERTA_SALDO_A_FAVOR(COD_TALONARIO, NRO_COMPROBANTE,
  COD_MOVIMIENTO_FONDO, COD_CLIENTE, FECHA, MONTO, SALDO)` devuelve `RESULTADO`/`MENSAJE_ERROR`.
- La base local tiene sin aplicar los scripts 32, 38, 85 y 89 del repositorio central, todos sobre
  `PROC_PROCESAR_PAGOS_YF`: la versión que hoy devuelve `RDB$PROCEDURE_SOURCE` local es la del 2026-11-19.

## Goals / Non-Goals

**Goals:**
- Una sola rutina de reparto en `SCRIPT`, usada por el importe recibido y por el excedente de `CANCELA`.
- Cambio de SP con firma compatible para cualquier otro llamador.

**Non-Goals:**
- Tocar `PROC_PROCESAR_PAGOS_YF_DET_COMP`, la emisión de comprobantes o el movimiento de fondos genérico.
- Repartir punitorios/gastos/descuentos de forma distinta a la actual: el total de cada cuota es el mismo que
  ya usa `CheckSel_CheckedChanged`.
- Línea "Pago a Cuenta." en el comprobante (Delphi): el saldo a favor queda trazado en `SALDOS_A_FAVOR`.

## Decisions

1. **Reparto por `FECHA_VENCIMIENTO` sobre toda la grilla, sin pasar por `CheckSel_CheckedChanged`.** Esa
   función destilda las posteriores del mismo crédito, lo que rompe un reparto que cruza créditos. La rutina
   nueva (`distribuirImporteCuotas(importe, desdeFila)`) arma la lista de índices ordenada por
   `FECHA_VENCIMIENTO` (desempate: índice de grilla), asigna `CANCELA` y marca selección con
   `FuncionesGrillas.seleccion` + `addFilaActiva`/`removeFilaActiva` con `refresh` apagado, como ya hace
   `CheckSel_CheckedChanged`, y al final recarga, corre `cargarTiposCompSemiMostrador`,
   `FormatearControles(-1)` y `SumaTatal`. Devuelve el sobrante. Alternativa descartada: llamar
   `CheckSel_CheckedChanged` por fila (orden de grilla y destildado de posteriores). Las validaciones de
   `CheckSel_CheckedChanged` al tildar (perfil seleccionado, período cerrado de `PROC_VALIDAR_PER_CERRADO_EMPR`,
   `BuscarZonayCobrador`) se corren una vez antes de repartir, con la primera cuota a tildar.
2. **Excedente de `CANCELA`**: en `validarDatos(row, 1)`, si el valor supera el total de la fila, se fija el
   total y se llama a la rutina con el excedente desde las filas sin tildar con vencimiento posterior. El
   sobrante que devuelva se acumula en una variable de formulario `saldoFavorExcedente`.
3. **Saldo a favor en pantalla**: lo calcula `SumaTatal`: con importe recibido, `importe − IMPUTYFACT.TOTAL`;
   sin importe, `saldoFavorExcedente`. Se guarda en `IMPUTYFACT.SALDO_FAVOR_COBRO` y se escribe en
   `TXTSALDOFAVORCOBRO`. Si con importe el resultado es negativo, `validardatos()` bloquea la grabación.
   Cualquier destildado manual o nuevo reparto pone `saldoFavorExcedente` en 0.
4. **Movimiento de fondos**: `movFondo.Total` y `movFondo.SALDO_HABER` = total a cancelar (como hoy, con sus
   descuentos) + saldo a favor. El Haber completo va a la cuenta del cliente como hoy: el saldo a favor queda
   como crédito del cliente, igual que un pago a cuenta.
5. **SP: parámetro nuevo al final con default** (`IMPORTE_SALDO_A_FAVOR NUMERIC(18,2) = 0`, Firebird 3).
   Un llamador que no lo envía sigue igual. Alternativa descartada: SP nuevo para el saldo a favor llamado
   desde JS después del cobro: dos transacciones, el cobro podría quedar grabado sin su saldo.
6. **Validaciones antes de escribir**: negativo, o > 0 sin semi del movimiento → `RESULTADO = 0` + `ERROR`
   (contrato). La comparación del total usa Σ `CANCELA` + saldo. Se exceptúa `PRJ_SANAGUS_TUC` igual que hoy.
7. **Registro del saldo**: después de `PROC_GRABAR_MOV_FONDOS_JK3` y de leer `COD_TAL_IMPUTACION` /
   `NRO_COMPROBANTE_IMPU`, se llama a `PROC_INSERTA_SALDO_A_FAVOR` con `MONTO = SALDO = IMPORTE_SALDO_A_FAVOR`.
   Si devuelve `RESULTADO = 0`, se lanza la excepción nueva `EX_SALDO_FAVOR_COBRO` con su mensaje: el cobro ya
   escribió, así que devolver `RESULTADO = 0` dejaría el cobro grabado a medias; la excepción deshace todo
   (firebird-conventions: sin `WHEN ... DO`).
8. **Script del SP sobre la versión del repo**, no sobre la de la base local: parte de
   `aplicados/20261204-fl-7122-proc_procesar_pagos_yf.sql` (incluye 7099 y 7122). Por eso es requisito aplicar
   antes los scripts 32, 38, 85 y 89 y confirmar que el SP local coincide con ese archivo.

## Risks / Trade-offs

- [El script pisa cambios de otros si la base local no tiene 85/89, o si alguien modificó el SP después] →
  Task 1.1/1.2: aplicar los scripts del repositorio y comparar `RDB$PROCEDURE_SOURCE` con el archivo base
  antes de aplicar; si difiere, rebasar el script.
- [Otros llamadores de `PROC_PROCESAR_PAGOS_YF` desconocidos: `JKMT_DONDE_SE_USA` no se pudo correr] → Task
  1.3; el parámetro nuevo tiene default, así que un llamador que no lo envía no cambia.
- [El webservice `setProcesarPagosYF` arma la llamada con sus parámetros registrados] → Task 3.1 agrega
  `IMPORTE_SALDO_A_FAVOR`; tipo del parámetro a confirmar contra otro monto ya registrado (la tabla de tipos de
  JK3 no tiene mapeo documentado para `NUMERIC(18,2)`).
- [Semántica exacta de `PROC_INSERTA_SALDO_A_FAVOR` (por ejemplo, si exige comprobante no nulo)] → Task 1.4 lee
  su código antes de aplicar.
- [Cuotas con `FECHA_VENCIMIENTO` nula] → van al final del orden.
- [Redondeo] → asignaciones con `redondearMoneda`, igual que `SumaTatal`.

## Migration Plan

1. Aplicar 32, 38, 85 y 89 desde ClienteFlutterMigraciones ("Aplicar a esta base").
2. Rollback del SP extraído; aplicar `ap-74758-01` (excepción) y `ap-74758-02` (SP).
3. Parámetro del webservice, controles y eventos; compilar.
Rollback: `rollback/ap-74758-proc_procesar_pagos_yf-rollback.sql` y `DROP EXCEPTION EX_SALDO_FAVOR_COBRO`; el
JS vuelve a la versión previa con una nueva versión del evento.
