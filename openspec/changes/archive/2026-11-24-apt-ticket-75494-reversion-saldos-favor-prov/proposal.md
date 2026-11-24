**Tarea JKmate:** #6895 -- Analizar reasignación de anticipos de proveedor no identificado (Tepic)
**Ticket JKmate:** #75494 -- Proveedor no identificado

# Proposal

## Why

Al revertir en `abm/RevertirMovimientosFondos` un movimiento que consumió saldos a favor de proveedor
(una devolución hecha desde `abm/recupero_saldos_favor_proveedor`, o la futura reclasificación del
change `apt-ticket-75494-cambio-proveedor-no-identificado`), `PROC_SET_REVERTIR_MOV_FONDO_JK3` no les
devuelve el saldo: quedan con `SALDO = 0` y `COD_MOVIMIENTO_FONDO_DEV` apuntando a un movimiento
revertido. Del lado clientes esto ya se resuelve (`PROC_ACT_SALDO_FAVOR_CLI`). La reclasificación de
anticipos de proveedor no identificado (ticket 75494) necesita que la reversión sea segura antes de
habilitarse.

## What Changes

- Al revertir un movimiento, los `SALDOS_A_FAVOR_PROV` con `COD_MOVIMIENTO_FONDO_DEV` igual al
  movimiento revertido se liberan (`COD_MOVIMIENTO_FONDO_DEV = NULL`) y su `SALDO` se recalcula como
  `MONTO` menos lo imputado a cuotas de proveedores, con el mismo criterio de
  `PROC_GUARDAR_IMP_CUOTASPROV`. Cubre devoluciones (uno o varios saldos) y reclasificaciones.
- Se bloquea la reversión de una reclasificación (movimiento con `COD_MOVIMIENTO_FONDO_REF`) cuyo
  anticipo generado ya fue aplicado (`SALDO < MONTO`).
- Se bloquea la reversión de un movimiento cuyo saldo a favor de proveedor está devuelto o
  reclasificado (`COD_MOVIMIENTO_FONDO_DEV` con valor): primero hay que revertir la devolución o la
  reclasificación. Hoy esa reversión borra el saldo y deja huérfano el movimiento posterior.
- SP privado nuevo `PRV_ACT_SALDO_FAVOR_PROV` con el recálculo.

## Capabilities

### New Capabilities
- `RevertirMovimientosFondos/restauracion-saldos-favor-proveedor`: qué pasa con los saldos a favor de
  proveedor devueltos o reclasificados cuando se revierte el movimiento que los consumió, y cuándo la
  reversión se bloquea.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/<cod>-RevertirMovimientosFondos` (sin cambios de estructura
  ni de JS: la firma de los SPs no cambia). Indirectamente, `abm/recupero_saldos_favor_proveedor`
  (sus devoluciones pasan a ser reversibles con saldo restaurado).
- **Tools MCP**: ninguna de estructura.
- **Cambios de BD** (scripts en `db-scripts/RevertirMovimientosFondos/pendientes/`):
  - Nuevo: `PRV_ACT_SALDO_FAVOR_PROV`.
  - Modificados (misma firma): `PROC_SET_REVERTIR_MOV_FONDO_JK3`, `PROC_SET_REVERTIR_MOVF_CONTROL`.
  - Sin cambios de esquema.
- **Consumidores (`JKMT_DONDE_SE_USA` + `RDB$DEPENDENCIES`)**:
  - `PROC_SET_REVERTIR_MOV_FONDO_JK3` (riesgo MEDIO, solo lógica interna): webservice homónimo usado
    por `abm/RevertirMovimientosFondos` (`FORM_SCRIPTS`); SPs `PROC_SET_REVERTIR_MOV_FONDO` y
    `PROC_ANULAR_COMPROBANTE_VENTAS`.
  - `PROC_SET_REVERTIR_MOVF_CONTROL` (riesgo MEDIO, solo lógica interna): sin webservice; lo llaman
    `PROC_SET_REVERTIR_MOV_FONDO_JK3` y `PROC_ANULAR_COMPROBANTE_VENTAS` (anulación de comprobantes de
    ventas: los bloqueos nuevos solo aplican a movimientos con saldos a favor de proveedor).
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Relación**: `apt-ticket-75494-cambio-proveedor-no-identificado` depende de este change.
