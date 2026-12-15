# Design

## Context

- `CUOTAS_PROVEEDORES` (PK `COD_CREDITO_PROVEEDOR`, `CUOTA`, `PAGO`) guarda un renglón por pago: `MONTO_CUOTA` es el saldo de la cuota antes de ese pago, `MONTO_PAGADO` lo cancelado y `TOTAL` es una columna `COMPUTED BY (MONTO_CUOTA - (MONTO_PAGADO + PUNITORIO + GASTOS - DESCUENTO))`: no se asigna, se recalcula sola al cambiar `MONTO_CUOTA`/`MONTO_PAGADO`. En `SEMI_CREDITOS_CUOTAS_PROV`, `TOTAL` es una columna normal y sí se asigna. Al pagar parcialmente, `PROC_INS_SEMI_TEMP_CUO_PROVPAG` marca el pago y crea `PAGO + 1` por el resto. Sin triggers ni FKs hijas (verificado en Plenitud prod).
- `PROC_DESIMPUTAR_CUOTA_PROV(COD_CREDITO_PROVEEDOR, CUOTA, PAGO, TRANSACCION, PCOD_CREDITO_CUOTA)` deja el pago en 0. Solo si el último pago de la cuota está pendiente lo borra, manda el pago desimputado al final (`PAGO_AUX + 1`) y renumera recalculando `MONTO_CUOTA`. Si el último pago está cancelado no hace nada más, y ahí está el defecto.
- Lo llaman `PROC_SET_REVERTIR_MOV_FONDO_JK3` (por cada cuota con `COD_MOVIMIENTO_FONDO` = movimiento revertido) y `PROC_SET_SEMICRECUOPROV_JK3` (desimputación manual con `TRANSACCION`, que también actualiza `SEMI_CREDITOS_CUOTAS_PROV`).
- El cuerpo del SP es idéntico en DESARROLLO y en Plenitud prod.

## Goals / Non-Goals

**Goals:**
- Dejar consistentes los 6 créditos de Plenitud con un script reejecutable y su respaldo.
- Que desimputar cualquier pago (intermedio o no) deje la cuota con un solo pendiente al final por el saldo real.

**Non-Goals:**
- Cambiar la firma del SP, los webservices o los formularios.
- Detectar o corregir automáticamente otras cuotas inconsistentes en otros clientes (se deja la consulta de detección en el script para usarla a mano).
- Investigar la causa original de 30494 y 36033 (pendientes duplicados sin pagos): se corrigen con la misma regla.

## Decisions

### D1. Regla única de reconstrucción de una cuota
Importe original = `MONTO_CUOTA` del `PAGO` 1. Los pagos con `MONTO_PAGADO > 0` se renumeran 1..n en su orden actual de `PAGO`, con `MONTO_CUOTA` acumulado (`TOTAL` se recalcula solo). Los pendientes se borran y, si queda saldo > 0, se inserta un único pendiente n+1 copiando `COD_CREDITO_IMPUTACION`, `FECHA_VENCIMIENTO`, `OBSERVACIONES` del PAGO 1 original. La usa el script de datos. La regla sale de la lógica que ya tenía el SP para el caso "último pendiente", así que no es un criterio nuevo.

Resultado esperado del script:

| Crédito | Pagos cancelados | Pendiente final |
|---|---|---|
| 37231 (fact 68) | PAGO 1 OP 7.400.334 (MONTO_CUOTA 7.620.000) | PAGO 2: 219.666 |
| 37229 (fact 69) | PAGO 1 OP 5.797.012 (MONTO_CUOTA 6.022.500) | PAGO 2: 225.488 |
| 31300 | PAGO 1 OP 474.145 (MONTO_CUOTA 475.000) | PAGO 2: 855 |
| 36138 | PAGO 1 Ret 53.581,75 (2.550.491), PAGO 2 Ret 3.858 (2.496.909,25), PAGO 3 OP 2.493.050,25 (2.493.051,25) | PAGO 4: 1,00 |
| 30494 | - | PAGO 1: 800.000 |
| 36033 | - | PAGO 1: 1.950.000 |

En 37231 y 37229 las dos retenciones ya están revertidas (sus pagos figuran en 0), así que el pendiente es la suma de ambas: 205.950 + 13.716 y 165.263 + 60.225.

### D2. Script de datos como `EXECUTE BLOCK` por crédito, en dos pasadas
Para no chocar con la PK al renumerar: primera pasada mueve los pagos cancelados a `PAGO + 1000`; segunda pasada los renumera a 1..n con el acumulado; después borra los pendientes y crea el pendiente final. Está acotado a los 6 créditos por lista explícita y es idempotente: reejecutarlo sobre una cuota ya sana la deja igual. Es una excepción documentada a "acceso vía SP": es una corrección puntual de datos, no lógica de negocio.

### D3. Fix del SP: quitar la condición de "último pendiente" para el reordenamiento
Si `PAGO_AUX <> PAGO` (el desimputado no es el último):
1. Si el último está pendiente, se borra como hoy (en la real y, con `TRANSACCION`, en la SEMI).
2. Siempre: el desimputado pasa a `MAX(PAGO) + 1` y se renumera todo recalculando `MONTO_CUOTA` (en la real `TOTAL` es calculado y acompaña solo). Lo mismo pasa en la SEMI para la transacción, donde sí se asigna `TOTAL`.

El desimputado queda último y su `MONTO_CUOTA` resulta igual al saldo real. Si el desimputado ya era el último, no cambia nada: su `MONTO_CUOTA` ya es el saldo previo. Alternativa descartada: reconstruir con la regla D1 dentro del SP. Es más cambio, y reescribe pendientes que el reordenamiento actual ya resuelve.

Simulación de la factura 68 con el fix: revertir Ret FUENTE -> [ICA 7.620.000/13.716, OP 7.606.284/7.400.334, pendiente 205.950]. Revertir Ret ICA -> se borra el pendiente 205.950 -> [OP 7.620.000/7.400.334, pendiente 219.666].

## Risks / Trade-offs

- **Objeto compartido** (riesgo MEDIO, misma firma): cambia el resultado en `RevertirMovimientosFondos` e `imputacion_comprobantes_compras` solo cuando se desimputa un pago intermedio, el caso que hoy deja datos inconsistentes. Mitigación: probar en DESARROLLO los dos caminos (último pendiente y último cancelado) desde ambos formularios.
- **Script en base de cliente**: lo corre el desarrollador a mano, sin pasar por `aplicados/` (regla de `db-scripts/README.md`). Mitigación: respaldo de las 17 filas en `rollback/` y consulta de verificación antes y después.
- **36138 queda con pendiente de 1,00**: es el saldo matemático. Si el cliente prefiere cerrarlo, se resuelve aparte con un ajuste.
- **Versiones del SP en otros clientes**: la versión de Plenitud es igual a la de DESARROLLO. Al llevar el fix a otro cliente, comparar primero.
