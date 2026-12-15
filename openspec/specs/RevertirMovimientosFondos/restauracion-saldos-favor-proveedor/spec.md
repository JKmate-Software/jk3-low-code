# restauracion-saldos-favor-proveedor Specification

## Purpose

Define cómo quedan los saldos a favor de proveedor (`SALDOS_A_FAVOR_PROV`) que un movimiento de fondos
devolvió o reclasificó cuando ese movimiento se revierte, y cuándo la reversión se bloquea para no
dejar saldos inconsistentes.

## Requirements

### Requirement: Restaurar los saldos consumidos por el movimiento revertido
Al revertir un movimiento con `PROC_SET_REVERTIR_MOV_FONDO_JK3`, cada fila de `SALDOS_A_FAVOR_PROV` con
`COD_MOVIMIENTO_FONDO_DEV` igual al movimiento revertido MUST quedar con `COD_MOVIMIENTO_FONDO_DEV` en
`NULL` y `SALDO` igual a `MONTO` menos la suma de `CUOTAS_PROVEEDORES.MONTO_PAGADO` imputada por su
movimiento de origen (`COD_MOVIMIENTO_FONDO`) o, si no tiene, por su `COD_COMPROBANTE_PROVEEDOR`.

#### Scenario: Revertir una devolución de un saldo sin aplicar
- **WHEN** un pago de 34.940 generó un saldo a favor sin aplicar, se devolvió completo desde
  `abm/recupero_saldos_favor_proveedor` (`PROC_DEV_SAL_FAV_PROV_X_COD_JK3`) y luego se revierte la
  devolución en `abm/RevertirMovimientosFondos`
- **THEN** el saldo vuelve a `SALDO` 34.940 con `COD_MOVIMIENTO_FONDO_DEV` en `NULL` y aparece otra vez en
  `PROC_GET_SALDOS_A_FAVOR_PROV` para ese proveedor

#### Scenario: Revertir una devolución de un saldo aplicado en parte
- **WHEN** un saldo de `MONTO` 10.000 tenía 4.000 imputados a cuotas de proveedor, se devolvieron los
  6.000 restantes y se revierte la devolución
- **THEN** el saldo queda con `SALDO` 6.000

#### Scenario: Revertir una devolución de varios saldos
- **WHEN** una devolución consumió dos saldos del mismo proveedor y se revierte
- **THEN** cada saldo recupera su propio `SALDO` (`MONTO` menos lo imputado a cada uno), no un reparto del
  total del movimiento

#### Scenario: Revertir una reclasificación
- **WHEN** un movimiento de reclasificación (con `COD_MOVIMIENTO_FONDO_REF` = pago original) dejó el saldo
  del proveedor no identificado en 0 y creó un saldo para el proveedor real sin aplicar, y se revierte
- **THEN** el saldo del proveedor real se elimina, como cualquier saldo generado por un movimiento
  revertido, y el saldo del proveedor no identificado vuelve a su valor anterior con
  `COD_MOVIMIENTO_FONDO_DEV` en `NULL`

#### Scenario: Movimiento sin saldos de proveedor consumidos
- **WHEN** se revierte un movimiento que no figura como `COD_MOVIMIENTO_FONDO_DEV` de ningún saldo
- **THEN** la reversión se comporta igual que antes de este cambio

### Requirement: Bloquear la reversión de una reclasificación con el anticipo ya aplicado
`PROC_SET_REVERTIR_MOVF_CONTROL` MUST devolver `RESULTADO` 0 con un mensaje cuando el movimiento a
revertir tiene `COD_MOVIMIENTO_FONDO_REF` y algún `SALDOS_A_FAVOR_PROV` generado por él tiene
`SALDO < MONTO`. La reversión no aplica ningún cambio.

#### Scenario: Anticipo reclasificado ya imputado
- **WHEN** el proveedor real ya imputó parte del anticipo reclasificado a una factura y se intenta revertir
  la reclasificación en `abm/RevertirMovimientosFondos`
- **THEN** se muestra "El anticipo generado por esta reclasificación ya fue aplicado a comprobantes del
  proveedor. Desimpute primero esos comprobantes" y el movimiento no se revierte

#### Scenario: Pago común con imputaciones
- **WHEN** se revierte un pago a proveedor sin `COD_MOVIMIENTO_FONDO_REF` cuyo saldo a favor ya está
  aplicado en parte
- **THEN** la reversión sigue desimputando las cuotas como hasta ahora (no se bloquea)

### Requirement: Bloquear la reversión de un movimiento con saldo devuelto o reclasificado
`PROC_SET_REVERTIR_MOVF_CONTROL` MUST devolver `RESULTADO` 0 con un mensaje cuando algún
`SALDOS_A_FAVOR_PROV` generado por el movimiento a revertir (`COD_MOVIMIENTO_FONDO`) tiene
`COD_MOVIMIENTO_FONDO_DEV` con valor. La reversión no aplica ningún cambio.

#### Scenario: Revertir el pago original de un saldo reclasificado
- **WHEN** se intenta revertir el pago al proveedor no identificado cuyo saldo ya fue reclasificado al
  proveedor real
- **THEN** se muestra "El saldo a favor de este movimiento fue devuelto o reclasificado. Revierta primero
  ese movimiento" y el pago no se revierte

#### Scenario: Revertir el pago original después de revertir la devolución
- **WHEN** primero se revierte la devolución (el saldo queda con `COD_MOVIMIENTO_FONDO_DEV` en `NULL`) y
  después el pago original
- **THEN** el pago se revierte como hasta ahora y su saldo a favor se elimina
