# RevertirMovimientosFondos/desimputacion-cuotas-proveedores Specification

## Purpose

Define cómo queda una cuota de proveedor (`CUOTAS_PROVEEDORES`) cuando se desimputa uno de sus pagos, ya sea al revertir un movimiento de fondos o al desimputar desde la imputación de comprobantes de compras, para que el saldo pendiente sea siempre el importe realmente adeudado.

## Requirements

### Requirement: Una cuota de proveedor tiene a lo sumo un pago pendiente, al final
Después de desimputar un pago con `PROC_DESIMPUTAR_CUOTA_PROV`, la cuota MUST quedar con los pagos cancelados (`MONTO_PAGADO` > 0) primero, en su orden de imputación, y con un único pago pendiente (`MONTO_PAGADO` = 0) como último `PAGO`, por el saldo de la cuota.

#### Scenario: Revertir una retención intermedia con la orden de pago ya aplicada
- **WHEN** una cuota de 7.620.000 tiene PAGO 1 Ret FUENTE 205.950, PAGO 2 Ret ICA 13.716 y PAGO 3 orden de pago 7.400.334, y se revierte en `RevertirMovimientosFondos` el movimiento de la Ret FUENTE
- **THEN** la cuota queda con PAGO 1 Ret ICA (`MONTO_CUOTA` 7.620.000), PAGO 2 orden de pago (`MONTO_CUOTA` 7.606.284) y PAGO 3 pendiente con `MONTO_CUOTA` 205.950

#### Scenario: Revertir la segunda retención después de la primera
- **WHEN** sobre la cuota del escenario anterior se revierte también el movimiento de la Ret ICA
- **THEN** la cuota queda con PAGO 1 orden de pago (`MONTO_CUOTA` 7.620.000, `MONTO_PAGADO` 7.400.334) y PAGO 2 pendiente con `MONTO_CUOTA` 219.666, y la grilla de `1111210176-pagoaproveedores` muestra un solo renglón con saldo 219.666

#### Scenario: Desimputar un pago cuando el último está pendiente
- **WHEN** una cuota tiene PAGO 1 cancelado y PAGO 2 pendiente por el resto, y se desimputa el PAGO 1
- **THEN** el pago pendiente se elimina y la cuota queda con un único PAGO 1 pendiente por el total de la cuota, igual que antes de este cambio

#### Scenario: Desimputar el último pago de la cuota
- **WHEN** se desimputa el pago de mayor número de la cuota y ese pago estaba cancelado
- **THEN** ese pago queda pendiente con su `MONTO_CUOTA` igual al saldo previo, sin renumerar el resto

### Requirement: El saldo previo de cada pago es coherente con los anteriores
Para cada pago de la cuota, `MONTO_CUOTA` MUST ser el `MONTO_CUOTA` del PAGO 1 (importe original de la cuota) menos la suma de `MONTO_PAGADO` de los pagos anteriores, y `TOTAL` MUST ser `MONTO_CUOTA - MONTO_PAGADO`.

#### Scenario: Saldo pendiente igual a lo no cancelado
- **WHEN** termina una desimputación sobre una cuota
- **THEN** el `MONTO_CUOTA` del pago pendiente es igual al importe original de la cuota menos la suma de `MONTO_PAGADO` de todos los pagos cancelados

### Requirement: La tabla temporal de imputación sigue a la real
Cuando la desimputación viene de `PROC_SET_SEMICRECUOPROV_JK3` (con `TRANSACCION`), `SEMI_CREDITOS_CUOTAS_PROV` MUST reflejar la misma renumeración y los mismos `MONTO_CUOTA`/`TOTAL` que `CUOTAS_PROVEEDORES` para esa transacción.

#### Scenario: Desimputar un pago intermedio desde imputación de comprobantes de compras
- **WHEN** en `imputacion_comprobantes_compras` se desimputa un pago que tiene después un pago cancelado y se graba con `BTN_GRABAR`
- **THEN** la grilla de la transacción muestra los mismos pagos, números y saldos que quedan en `CUOTAS_PROVEEDORES`
