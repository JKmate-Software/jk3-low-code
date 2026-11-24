# Tasks

## 1. Respaldo de los objetos existentes

- [x] 1.1 Extraer con `extract_ddl` (`jk3-*`) el DDL vigente de `PROC_SET_REVERTIR_MOVF_CONTROL` a
  `db-scripts/RevertirMovimientosFondos/rollback/apt-75494-revertir-movf-control-rollback.sql`
  (envuelto en `SET TERM`) y verificar que el archivo compila en seco (misma firma que el pendiente).
- [x] 1.2 Extraer igual el DDL vigente de `PROC_SET_REVERTIR_MOV_FONDO_JK3` a
  `db-scripts/RevertirMovimientosFondos/rollback/apt-75494-revertir-mov-fondo-saldos-prov-rollback.sql`
  y verificar que coincide con la versión de la que parte el pendiente (comentarios de 2026-10-16 y
  2026-11-05 presentes); si difiere, actualizar el pendiente antes de seguir.

## 2. Base de datos (en este orden)

- [x] 2.1 Crear `PRV_ACT_SALDO_FAVOR_PROV` con
  `db-scripts/RevertirMovimientosFondos/pendientes/apt-75494-prv-act-saldo-favor-prov.sql`; verificar
  con `describe-procedure` que existe con el parámetro `P_COD_SALDO_FAVOR`.
- [x] 2.2 Aplicar `db-scripts/RevertirMovimientosFondos/pendientes/apt-75494-revertir-movf-control.sql`
  (bloqueos nuevos en `PROC_SET_REVERTIR_MOVF_CONTROL`); verificar con `describe-procedure` que la firma
  no cambió y que el cuerpo contiene los dos bloqueos.
- [x] 2.3 Aplicar `db-scripts/RevertirMovimientosFondos/pendientes/apt-75494-revertir-mov-fondo-saldos-prov.sql`
  (restauración en `PROC_SET_REVERTIR_MOV_FONDO_JK3`); verificar que la firma no cambió y que el bloque
  `PRV_ACT_SALDO_FAVOR_PROV` quedó después del `DELETE FROM SALDOS_A_FAVOR_PROV`.

## 3. Verificación funcional en DESARROLLO

- [x] 3.1 Devolución de un saldo: devolver desde `abm/recupero_saldos_favor_proveedor` un saldo sin
  aplicar, revertir la devolución en `abm/RevertirMovimientosFondos` y verificar con `SELECT` que el
  saldo vuelve a `SALDO = MONTO` con `COD_MOVIMIENTO_FONDO_DEV` nulo (escenario "Revertir una devolución
  de un saldo sin aplicar").
- [x] 3.2 Devolución de un saldo aplicado en parte y de varios saldos a la vez: verificar que cada saldo
  queda con `MONTO` menos lo imputado en `CUOTAS_PROVEEDORES`.
- [x] 3.3 Bloqueo por saldo devuelto: con una devolución vigente, intentar revertir el pago original y
  verificar el mensaje "El saldo a favor de este movimiento fue devuelto o reclasificado..." sin cambios
  en la base; después revertir la devolución y luego el pago, y verificar que el pago se revierte.
- [x] 3.4 Sin regresión: revertir un pago a proveedor común con cuotas imputadas y un cobro de cliente;
  verificar que el resultado (cuotas desimputadas, saldos borrados) es el mismo que antes.
- [x] 3.5 Sin regresión en `PROC_ANULAR_COMPROBANTE_VENTAS`: anular un comprobante de ventas con
  movimiento de fondos y verificar que termina igual que antes.
  Verificada por SQL con ok del desarrollador (2026-11-24): la única factura no contabilizada de
  DESARROLLO (F-0000-00002423, mov. 719708) pasa `PROC_SET_REVERTIR_MOVF_CONTROL` con `RESULTADO` 1 y
  ningún comprobante de ventas tiene movimiento con `SALDOS_A_FAVOR_PROV`; la reversión que ejecuta la
  anulación quedó probada en 3.4.
- [ ] 3.6 Reclasificación (restauración y bloqueo por anticipo aplicado): queda para las pruebas de
  `apt-ticket-75494-cambio-proveedor-no-identificado`, que es quien crea esos movimientos; anotar aquí
  el resultado cuando se ejecuten.

## 4. Testing automatizado (Playwright)

- [x] 4.1 `RevertirMovimientosFondos` y `recupero_saldos_favor_proveedor` ya están en
  `playwright/formularios.json`: correr `npm test -- -g "RevertirMovimientosFondos"` y
  `npm test -- -g "recupero_saldos_favor_proveedor"` y verificar que pasan (smoke; no valida el circuito,
  que se cubre en el grupo 3).

## Workflow follow-up

- Aplicar este change antes de habilitar `apt-ticket-75494-cambio-proveedor-no-identificado`.
- Archivar con `jkmate-archive` y subir la migración de los tres SPs.
