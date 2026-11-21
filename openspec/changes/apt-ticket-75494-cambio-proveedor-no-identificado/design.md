# Design

## Context

- Molde de grabación: `PROC_GEN_TRASL_ANT_PROV_JK3` (traslado de anticipos de proveedor). Numera con
  `PROC_GET_INS_NRO_COMP_FONDO` (inserta en `COMPROBANTES`), asigna `COMPROBANTES.COD_PROVEEDOR`, inserta
  `MOVIMIENTOS_FONDOS` (`MODULO 'MOD_COMPRA'`) y dos renglones en `DET_MOVIMIENTOS_FONDOS`. El asiento lo
  genera después la contabilización estándar a partir del detalle.
- Molde de consumo de saldo: `PROC_DEV_SAL_FAV_PROV_X_COD_JK3` (devolución): `SALDO = 0` +
  `COD_MOVIMIENTO_FONDO_DEV`. Cuenta del anticipo: `PROC_CUENTA_HABER_DEV_SAL_PROV` (renglones DEBE del
  pago original, prorrateados por saldo / total).
- La reversión de estos movimientos la resuelve `apt-ticket-75494-reversion-saldos-favor-prov`.
- UX de referencia: `cambioClientesCobroNoImputado` (emisor -> receptor -> botón). Combos tipo/talonario:
  `100385020-generar_traslado_anticipo_cl` (`ddlTipCom` con `PROC_GET_TIPO_COMP_X_TCUSUMOD`, `ddlTal`
  con `PROC_GET_TALONARIOS_ACT_X_TC`).

## Goals / Non-Goals

**Goals:** formulario + 2 SPs nuevos + macro, sin tocar objetos existentes.

**Non-Goals:** historial aparte (el movimiento ya guarda usuario, fecha y vínculo `REF`); reclasificar
saldos de otros proveedores; tocar `PROVEEDORES_ANTICIPOS`; imprimir el comprobante (se puede agregar
después).

## Decisions

1. **Vínculo por `COD_MOVIMIENTO_FONDO_REF`, no `_ASOC`.** `_ASOC` lo usan unas 40 rutinas de traslado
   de anticipos e IVA (5530 movimientos en Tepic); `_REF` no tiene uso en Tepic. Decidido con el
   desarrollador.
2. **Un movimiento por saldo** (pedido del desarrollador): cada anticipo nuevo queda ligado a su propio
   movimiento y se revierte por separado.
3. **Selección múltiple por un parámetro BLOB** `P_SALDOS` con los `COD_SALDO_FAVOR` separados por `;`
   (convención: nada de webservices en loop). El SP lo recorre con `POSITION`/`SUBSTRING`.
4. **Validar todo antes de escribir.** Primer pase: macro, parámetros, período cerrado
   (`PROC_VALIDAR_PER_CERRADO_EMPR` con `MOD_COMPRA`) y cada saldo (del no identificado, `SALDO > 0`, sin
   `DEV`, con movimiento no revertido). Segundo pase: grabación. Así `RESULTADO = 0` nunca deja cambios a
   medias, sin usar `WHEN ... DO`.
5. **Prorrateo por cuenta.** Por cada renglón DEBE del pago original: importe = `ROUND(SALDO * DEBE /
   TOTAL, 2)`; la diferencia de redondeo se suma al último renglón para que el total sea exactamente el
   saldo. En la práctica el pago tiene una sola cuenta de anticipo.
6. **Saldo nuevo con `INSERT` directo** (`GEN_SALDOS_A_FAVOR_PROV`) en vez de
   `PROC_INSERTAR_SALDO_FAVOR_PROV`, que devuelve contrato en vez de excepción y obligaría a capturarlo.
7. **Tipo de comprobante en un SELECT AJAX** (CTRL-01) con `PROC_GET_TIPO_COMP_X_TCUSUMOD` filtrado a
   `Movimientos varios`, y talonario encadenado (EVT-04, `CAMPO_FILTRO COD_TIPO_COMPROBANTE`). El SP igual
   valida que el tipo sea `Movimientos varios`.
8. **Macro leída por `REQUISITS`** en el JS (convención: no consultar `CONFIGURACION_GENERAL` con
   llamadas directas); el SP la lee del lado base.
9. **Grilla SELGRID** (GRID-01) con `modoMultiseleccion`; columnas de importe con `jk_Numero` (GRID-02);
   fechas con `moment` en `ONPINTARCELDA` (EVT-03).

## Risks / Trade-offs

- [El operador elige un tipo con asiento asociado propio (`COD_ASIENTO_ASOCIADO`) que pisa las cuentas]
  -> verificar en pruebas el asiento generado; documentar en la ayuda que el tipo no debe tener cuentas
  fijas.
- [Pago original con varias cuentas DEBE] -> prorrateo con ajuste de redondeo (decisión 5).
- [Concurrencia: dos usuarios reclasifican el mismo saldo] -> la validación previa y el `UPDATE` con
  `COD_MOVIMIENTO_FONDO_DEV IS NULL` en la condición; si el `UPDATE` no afecta una fila se lanza la
  excepción nueva `EX_SALDO_PROV_NO_DISPONIBLE` y Firebird deshace todo lo grabado en esa ejecución (no
  hay excepción genérica reutilizable en la base).

## Migration Plan

1. Aplicar `apt-ticket-75494-reversion-saldos-favor-prov`.
2. Producción: script de la macro; Tepic da de alta el proveedor "PROVEEDOR NO IDENTIFICADO", carga su
   código en la macro y crea el tipo de comprobante y talonario de reclasificación.
