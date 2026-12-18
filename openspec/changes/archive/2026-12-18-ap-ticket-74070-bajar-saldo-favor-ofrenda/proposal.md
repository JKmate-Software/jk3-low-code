**Tarea JKmate:** #7336 -- Plenitud: bajar a 0 el saldo a favor del documento P-0101-00003893 (La Ofrenda)
**Ticket JKmate:** #74070 -- Inconsistencia documento

# Proposal

## Why

Plenitud pidió bajar el saldo del documento P-0101-00003893 (La Ofrenda SA, proveedor 12130), sin eliminar el documento. Es un cruce
de cuentas del 19/09/2025 por $1.436.878 que no se imputó a ninguna factura.

Medido en plenitud-prod el 17/12/2026:

- `SALDOS_A_FAVOR_PROV` 5473 conserva el saldo completo, 1.436.878.
- Todas las cuotas del proveedor están pagas. No hay factura contra la cual imputarlo.

## What Changes

- En plenitud-prod, `SALDOS_A_FAVOR_PROV.SALDO` del registro 5473 pasa de 1.436.878 a 0. El documento deja de aparecer como saldo
  disponible.
- El documento (movimiento 1160363) y su asiento (1896716) no cambian.

Fuera de alcance:

- **La cuenta corriente y la contabilidad.** La cuenta corriente resta el pago completo, así que La Ofrenda sigue con 1.436.878 a
  favor: es la diferencia exacta entre sus facturas y sus pagos. Lo mismo queda en la cuenta 22050101. Sacarlo de ahí requiere un
  asiento o un documento de ajuste, que define la contadora de Plenitud.
- Revertir o anular el documento: el cliente pidió conservarlo.

## Capabilities

### New Capabilities

Ninguna. Es una corrección de datos, sin cambio de comportamiento del sistema (`skip_specs: true`).

### Modified Capabilities

Ninguna.

## Impact

- **Código / formulario afectado**: ninguno. El documento deja de ofrecerse en Imputación de comprobantes de compras y en la consulta
  de saldos a favor de proveedores.
- **Tools MCP estructurales**: ninguna.
- **Cambios de BD**: sin cambios de esquema. En plenitud-prod se actualiza 1 fila. No se aplica nada en DESARROLLO ni se sube por
  migraciones.
- **Scripts**: `db-scripts/PLENITUD_SALDO_OFRENDA_T74070/otras-bases/`, 01 a 03.
- **Dependencias nuevas** en `dependencias.json`: ninguna.
