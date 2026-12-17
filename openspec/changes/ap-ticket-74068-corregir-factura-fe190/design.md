# Design

## Context

Ver el motivo y los valores en proposal.md. Lo que condiciona la solución:

- `TOTAL` es una columna calculada en `COMPROBANTES_PROVEEDORES`, `DET_COMPROBANTES_PROVEEDORES` y `CUOTAS_PROVEEDORES`. Alcanza con
  corregir `NETO` y `MONTO_CUOTA`.
- Esas tablas no tienen triggers de actualización, así que el cambio no regenera el asiento ni las retenciones.
- `PERIODOS_CERRADOS` cierra compras hasta el 01/01/2026. La factura es del 15/04/2026.
- plenitud-prod admite escritura directa hasta el 31/12/2026, con ok del desarrollador en cada ejecución.

## Goals / Non-Goals

**Goals:**

- Que factura, crédito, cuota y asiento tengan el mismo importe, y que el pago se pueda cargar sin sobrante.
- Que se aplique todo o nada y se pueda revertir.

**Non-Goals:**

- Un proceso para detectar o corregir otras facturas.

## Decisions

### D1. Corregir la factura antes de cargar el pago

Con la cuota en 911.166, un pago de 6.713.782 vuelve a dejar 5.802.616 de saldo a favor.

### D2. El pago lo carga Plenitud desde JK3

El sistema genera el movimiento, el asiento y la imputación. Alternativa descartada: deshacer la reversión por script. Habría que
borrar un movimiento y un asiento ya contabilizados, y rehacer la imputación a mano.

### D3. Valores fijos en el script

Cada `UPDATE` exige el valor anterior. Si algo cambió o la cuota ya se pagó, el bloque falla y deshace todo. Los valores anteriores
están en el script de rollback, sin tabla de respaldo.

### D4. Reusar la excepción `EX_TMP_75757`

Ya existe en plenitud-prod y admite un mensaje propio. Evita crear otro objeto en producción. Si se borró antes de aplicar, se
define una excepción nueva y el script modificado requiere un ok nuevo.

## Risks / Trade-offs

- **[Plenitud carga el pago antes de la corrección]** -> El script se detiene sin escribir. Hay que revertir ese pago o rehacer el
  cálculo de la cuota.
- **[El IVA de abril ya se presentó con la base anterior]** -> Se avisa a la contadora antes de aplicar.
- **[El filtro del servidor rechaza el bloque]** -> No se reescribe: lo corre el desarrollador a mano.

## Migration Plan

1. Correr los controles (01) y guardar el resultado.
2. Con el ok del desarrollador, aplicar 02 y repetir 01.
3. Plenitud carga el pago.
4. Para revertir: 03, después de revertir el pago si ya se cargó.
