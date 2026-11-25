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
   El saldo nuevo lleva solo `COD_MOVIMIENTO_FONDO` como origen, sin `COD_TALONARIO` ni `NRO_COMPROBANTE`:
   `CHK_SALDOS_A_FAVOR_PROV` admite un único origen por saldo (hallado en pruebas, task 2.7).
7. **Tipo de comprobante en un SELECT AJAX** (CTRL-01) con `PROC_GET_TIPO_COMP_X_TCUSUMOD` filtrado a
   `Movimientos varios`, y talonario encadenado (EVT-04, `CAMPO_FILTRO COD_TIPO_COMPROBANTE`). El SP igual
   valida que el tipo sea `Movimientos varios`.
8. **La macro la valida el SP, no el JS.** Si `PROVNOIDEN` no tiene valor,
   `PROC_LIST_SALDOS_PROV_NO_IDENT` devuelve `RESULTADO 0` con el mensaje y el JS lo muestra con `BSAlert`,
   dejando la grilla vacía. El JS nunca necesita el valor (la validación "proveedor real distinto del no
   identificado" la hace `PROC_INS_RECLASIF_SALDO_PROV`), así que no se usa `REQUISITS` ni se consulta
   `CONFIGURACION_GENERAL` desde el JS. Decidido con el desarrollador el 2026-11-24.
9. **Grilla SELGRID** (GRID-01) con `modoMultiseleccion`; columnas de importe con `jk_Numero` (GRID-02);
   fechas con `moment` en `ONPINTARCELDA` (EVT-03).
10. **Usuario de caja en el movimiento.** `PROC_INS_RECLASIF_SALDO_PROV` recibe `P_COD_USUARIO_CAJA`
   (obligatorio; el JS lo toma de `_usuario.COD_USUARIO_CAJA`) y lo guarda en `MOVIMIENTOS_FONDOS.COD_USUARIO`
   y `DET_MOVIMIENTOS_FONDOS.COD_USUARIO`; `COD_USUARIO_CREO` guarda el usuario logueado, como
   `PROC_GEN_TRASL_ANT_PROV_JK3`. Sin caja devuelve "El usuario no tiene caja asignada". Motivo:
   `RevertirMovimientosFondos` solo deja revertir a la caja que originó el movimiento (task 2.8).

## Risks / Trade-offs

- [El operador elige un tipo con asiento asociado propio (`COD_ASIENTO_ASOCIADO`) que pisa las cuentas]
  -> verificar en pruebas el asiento generado; documentar en la ayuda que el tipo no debe tener cuentas
  fijas.
- [Pago original con varias cuentas DEBE] -> prorrateo con ajuste de redondeo (decisión 5).
- [Concurrencia: dos usuarios reclasifican el mismo saldo] -> la validación previa y el `UPDATE` con
  `COD_MOVIMIENTO_FONDO_DEV IS NULL` en la condición; si el `UPDATE` no afecta una fila se lanza la
  excepción nueva `EX_SALDO_PROV_NO_DISPONIBLE` y Firebird deshace todo lo grabado en esa ejecución (no
  hay excepción genérica reutilizable en la base).
- [Verificación funcional incompleta: contabilización, período cerrado, imputación y reversión con anticipo
  aplicado o del pago original] -> la valida el cliente; las observaciones se resuelven en otro change.

## Migration Plan

1. Aplicar `apt-ticket-75494-reversion-saldos-favor-prov`.
2. Producción: script de la macro; Tepic da de alta el proveedor "PROVEEDOR NO IDENTIFICADO", carga su
   código en la macro y crea el tipo de comprobante y talonario de reclasificación.
