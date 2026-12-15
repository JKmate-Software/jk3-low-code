**Tarea JKmate:** #7234 -- [Ticket: 75711] FECHAS DE VENCIMIENTO EN CUPONES DE PAGO
**Ticket JKmate:** #75711 -- FECHAS DE VENCIMIENTO EN CUPONES DE PAGO

# Proposal

## Why

Al cobrar en `abm/imputyfacturacion` un cupón de Emisión de Chequeras con varios vencimientos, el recargo del vencimiento se sumaba en cada cuota del cupón (el caso del ticket: recargo 1000 que en la grilla aparecía como 2000) y el día exacto de un vencimiento tomaba el recargo del siguiente. La corrección ya se validó en la copia de Zunda; falta llevarla a DESARROLLO para que quede en la auditoría y se suba como migración.

## What Changes

- `PROC_CONSULTA_DEUDA_CONFIG` se reemplaza entero por la versión de Zunda (la vigente y más nueva) con la corrección:
  - el recargo del vencimiento se cobra una sola vez por cupón (`COD_TALONARIO_EMISION` + `NRO_COMPROBANTE_EMISION`), en su primera cuota no anulada;
  - vencimiento vigente: el primero con `FECHA_VENCIMIENTO >= FECHA_COTIZA` (antes `>`);
  - con vencimiento vigente se aplica su recargo aunque sea 0 (antes, con 0, quedaba el interés por mora);
  - pasado el último vencimiento, sin cambios: punitorio grabado más interés por mora.
- La versión que hoy está en DESARROLLO (script 94 del repositorio de migraciones, ticket 69531) es anterior: no lee `VENCIMIENTOS_COMPROBANTES`, calcula "en débito" con subconsultas en vez de `CUOTA_EN_DEBITO_CBU`/`CUOTA_EN_DEBITO_TARJ`, no ordena las cuotas y no devuelve `ID_UNICO_CUOTA`. Todo eso entra con este reemplazo.

## Capabilities

### New Capabilities

- `imputyfacturacion/recargo-vencimiento-cupon`: cómo la consulta de deuda de Imputación y facturación toma el recargo de los vencimientos de un cupón.

### Modified Capabilities

(ninguna)

## Impact

- **Código / formulario afectado**: ninguno se modifica. Consume el cambio `abm/imputyfacturacion` (`JK3-ADA/Inspect/1111111704-imputyfacturacion`, `FORM_SCRIPTS`) por el webservice `consultaDeudaAgrupSemi` → `PROC_CONSULTA_DEUDA_AGRUP_SEMI` → `PROC_CONSULTA_DEUDA_CONFIG` (riesgo MEDIO: cambia la lógica interna; la única diferencia de firma es una columna de salida nueva, `ID_UNICO_CUOTA`, que ningún consumidor lee).
- Otros consumidores en DESARROLLO (`RDB$DEPENDENCIES`): `PROC_CONSULTA_DEUDA_AGRUP` y `PROC_CONSULTA_DEUDA_AGRUP_SEMI2` (riesgo MEDIO, mismo motivo). `JKMT_DONDE_SE_USA` no encontró consumidores directos del SP.
- **Tools MCP**: ninguna (sin cambios estructurales de formulario).
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_CONSULTA_DEUDA_CONFIG` (`db-scripts/imputyfacturacion/pendientes/proc-consulta-deuda-config-recargo-cupon.sql`), con rollback de la versión actual. Sin cambios de esquema.
- **Dependencias nuevas**: ninguna.
- **Migración**: al archivar se sube el DDL a ClienteFlutterMigraciones; reemplaza en los clientes la versión del script 94.
