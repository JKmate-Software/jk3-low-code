**Ticket JKmate:** #75218 -- Error al revertir retenciones de una factura

# Proposal

## Why

En Plenitud, al revertir las retenciones (Ret FUENTE / Ret ICA) de una factura de proveedor que ya tenía la orden de pago aplicada, la factura vuelve a aparecer en `1111210176-pagoaproveedores` como pendiente por el total, y por duplicado, en lugar de quedar pendiente solo el importe de las retenciones revertidas. La causa es `PROC_DESIMPUTAR_CUOTA_PROV`: deja el pago revertido en 0 con su `MONTO_CUOTA` original y solo rearma la cuota cuando el último pago está pendiente. Si después del pago revertido hay un pago ya cancelado (caso típico en Colombia: retenciones al cargar la factura y orden de pago después), la cuota queda inconsistente. En la base de producción de Plenitud hay 6 créditos así (30494, 31300, 36033, 36138, 37229, 37231).

## What Changes

- **Corrección de datos (Plenitud)**: script que reconstruye las cuotas de los 6 créditos afectados en `CUOTAS_PROVEEDORES`: los pagos con importe quedan renumerados con su `MONTO_CUOTA` acumulado y el saldo queda en un único pago pendiente al final. Va con un respaldo previo de las filas actuales. Lo corre el desarrollador a mano en la base del cliente.
- **Corrección del proceso**: `PROC_DESIMPUTAR_CUOTA_PROV` rearma la cuota siempre que el pago desimputado no sea el último. Cuando el último pago está pendiente lo borra, como hoy. Cuando está cancelado, no borra nada: en los dos casos manda el pago desimputado al final y recalcula `MONTO_CUOTA` de cada pago, en la tabla real (donde `TOTAL` es calculado) y en `SEMI_CREDITOS_CUOTAS_PROV` si viene `TRANSACCION` (ahí también `TOTAL`). La firma no cambia.

## Capabilities

### New Capabilities
- `RevertirMovimientosFondos/desimputacion-cuotas-proveedores`: cómo queda una cuota de proveedor al desimputar uno de sus pagos (por reversión de un movimiento de fondos o desde la imputación de comprobantes de compras): un solo pago pendiente al final por el saldo y los pagos cancelados con su saldo previo coherente.

### Modified Capabilities
- (ninguna)

## Impact

- **Formularios afectados** (sin cambios de estructura ni de eventos):
  - `JK3-ADA/Forms/1111210262-RevertirMovimientosFondos/`: el webservice `PROC_SET_REVERTIR_MOV_FONDO_JK3` llama a `PROC_DESIMPUTAR_CUOTA_PROV` por cada cuota pagada con el movimiento revertido.
  - `JK3-ADA/Forms/111161049-imputacion_comprobantes_compras/`: `BTN_GRABAR_CLICK` llama al webservice `PROC_SET_SEMICRECUOPROV_JK3`, que desimputa con `PROC_DESIMPUTAR_CUOTA_PROV` (incluye la tabla `SEMI_CREDITOS_CUOTAS_PROV`).
  - `JK3-ADA/Forms/1111210176-pagoaproveedores/`: solo muestra el resultado (grilla de `PROC_GET_SEMI_PAGO_X_FILTRO`), sin cambios.
- **Consumidores por `JKMT_DONDE_SE_USA` / `RDB$DEPENDENCIES`** sobre `PROC_DESIMPUTAR_CUOTA_PROV` (cambio de lógica interna, misma firma):
  - `PROC_SET_REVERTIR_MOV_FONDO_JK3` -> `abm/RevertirMovimientosFondos` (`FORM_SCRIPTS`) (riesgo MEDIO).
  - `PROC_SET_SEMICRECUOPROV_JK3` -> `abm/imputacion_comprobantes_compras` (`BTN_GRABAR_CLICK`) (riesgo MEDIO).
- **Tools MCP**: no se necesitan (no hay cambios de controles ni de eventos).
- **Cambios de BD**: sin cambios de esquema. `CREATE OR ALTER PROCEDURE PROC_DESIMPUTAR_CUOTA_PROV` (DESARROLLO, misma firma; el cuerpo es idéntico en DESARROLLO y en Plenitud prod). Corrección de datos en `CUOTAS_PROVEEDORES` de Plenitud (6 créditos), con respaldo.
- **Dependencias nuevas**: ninguna en `dependencias.json`.
