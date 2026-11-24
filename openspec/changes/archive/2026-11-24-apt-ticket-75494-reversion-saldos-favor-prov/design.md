# Design

## Context

- `PROC_SET_REVERTIR_MOV_FONDO_JK3` (webservice homónimo, `abm/RevertirMovimientosFondos`) primero llama
  a `PROC_SET_REVERTIR_MOVF_CONTROL` y, si da `RESULTADO` 1, arma el movimiento inverso, desimputa las
  cuotas de proveedor del movimiento (`PROC_DESIMPUTAR_CUOTA_PROV`) y borra los `SALDOS_A_FAVOR_PROV`
  generados por él (`COD_MOVIMIENTO_FONDO = orig`).
- Para clientes ya restaura los saldos devueltos: `SALDOS_A_FAVOR.COD_MOVIMIENTO_FONDO_DEV = orig`
  -> `NULL` + `PROC_ACT_SALDO_FAVOR_CLI`. Para proveedores no hay equivalente.
- `PROC_DEV_SAL_FAV_PROV_X_COD_JK3` (devolución) y la reclasificación del ticket 75494 dejan el saldo con
  `SALDO = 0` y `COD_MOVIMIENTO_FONDO_DEV = <movimiento>`, sin guardar el saldo previo.
- El saldo vigente se puede recalcular: `PROC_GUARDAR_IMP_CUOTASPROV` ya lo define como `MONTO` menos
  `SUM(CUOTAS_PROVEEDORES.MONTO_PAGADO)` del movimiento de origen (o del comprobante de origen si el saldo
  nació de un comprobante).
- En DESARROLLO hay 15 devoluciones de proveedor, todas de un solo saldo y ninguna revertida.

## Goals / Non-Goals

**Goals:**
- Reversión de devoluciones y reclasificaciones de saldos de proveedor con saldo restaurado exacto,
  incluso con varios saldos por movimiento.
- Bloqueos que eviten saldos huérfanos o anticipos aplicados que desaparecen.

**Non-Goals:**
- Cambiar la firma de los SPs o el formulario `abm/RevertirMovimientosFondos`.
- Corregir devoluciones ya revertidas antes de este cambio (no hay ninguna en DESARROLLO).
- Tocar la lógica de saldos de clientes.

## Decisions

1. **Recalcular en vez de guardar el saldo previo.** `PRV_ACT_SALDO_FAVOR_PROV(P_COD_SALDO_FAVOR)` aplica
   la fórmula de `PROC_GUARDAR_IMP_CUOTASPROV`. Es exacto para uno o varios saldos y no requiere DDL.
   Alternativas descartadas: (a) una columna `SALDO_DEVUELTO` (DDL sobre una tabla central y sin dato
   para las devoluciones existentes); (b) usar el `TOTAL` del movimiento (no sirve con varios saldos).
   Decidido por el desarrollador.
2. **Restaurar en el SP de reversión, después del `DELETE` de saldos.** El bloque nuevo va a continuación
   de `DELETE FROM SALDOS_A_FAVOR_PROV WHERE COD_MOVIMIENTO_FONDO = orig`, igual que el de clientes, y
   reutiliza la variable `COD_SALDO_A_FAVOR`. La desimputación de cuotas del movimiento revertido ya
   ocurrió antes y no afecta a los saldos restaurados (su movimiento de origen es otro).
3. **Bloqueos en `PROC_SET_REVERTIR_MOVF_CONTROL`**, que ya es el lugar de las validaciones previas y
   corta antes de cualquier escritura:
   - Reclasificación con anticipo aplicado: `MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_FONDO_REF` con valor +
     `SALDOS_A_FAVOR_PROV` del movimiento con `SALDO < MONTO`. Se limita a movimientos con `REF` para no
     cambiar la reversión de pagos comunes, que hoy desimputan las cuotas solos.
   - Saldo devuelto o reclasificado: `SALDOS_A_FAVOR_PROV` del movimiento con `COD_MOVIMIENTO_FONDO_DEV`
     con valor. Sin este bloqueo, revertir el pago borra el saldo y deja la devolución o la
     reclasificación huérfana.
4. **`PRV_` sin contrato de retorno** (convención: lo llama otro SP en la misma transacción).

## Risks / Trade-offs

- [`PROC_ANULAR_COMPROBANTE_VENTAS` también llama a los dos SPs] -> los bloqueos solo se activan con
  saldos a favor de proveedor, que la anulación de ventas no genera; se verifica con una anulación de
  ventas en las pruebas.
- [Un pago con saldo devuelto que hoy se revertía deja de poder revertirse directamente] -> comportamiento
  buscado; el mensaje indica revertir primero la devolución o la reclasificación.
- [Saldos de comprobante (`COD_MOVIMIENTO_FONDO` nulo) imputados por `COD_COMPROBANTE_PROVEEDOR`] -> misma
  fórmula que `PROC_GUARDAR_IMP_CUOTASPROV`; caso cubierto en las pruebas si hay datos.

## Migration Plan

Aplicar en orden: `PRV_ACT_SALDO_FAVOR_PROV`, `PROC_SET_REVERTIR_MOVF_CONTROL`,
`PROC_SET_REVERTIR_MOV_FONDO_JK3`. Rollback: los respaldos de `rollback/` y `DROP PROCEDURE
PRV_ACT_SALDO_FAVOR_PROV`. Se aplica antes que `apt-ticket-75494-cambio-proveedor-no-identificado`.
