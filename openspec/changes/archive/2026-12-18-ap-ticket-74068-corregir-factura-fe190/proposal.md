**Tarea JKmate:** #7335 -- Plenitud: corregir importe de la factura FE190 (Javier Salazar) para poder imputar el pago completo
**Ticket JKmate:** #74068 -- Corrección inconsistencia documento

# Proposal

## Why

Plenitud reclamó que el pago P-0101-00010090 a Javier Alberto Salazar Gómez (proveedor 14149) seguía con $5.802.616 por imputar,
aunque pagaba completa la factura 0-0000-000FE190. El pago estaba bien: la factura quedó grabada por menos de lo que vale.

Medido en plenitud-prod el 17/12/2026:

- El renglón 1 tiene importe 6.022.711, pero `NETO` 220.095, que es el valor del renglón 2. El encabezado repite ese neto.
- La factura suma 1.584.505. El crédito (30322) y el asiento (2637795) tienen el valor correcto, 7.387.121. La diferencia es
  5.802.616, el saldo reclamado. Las retenciones (662.498 y 10.841) también están calculadas sobre 6.022.711.
- El 30/11/2026 la caja CTESORERIA (usuario MOCAMPO) revirtió el pago con A-0101-00009334. El saldo a favor desapareció, pero la
  factura quedó con 911.166 pendientes en lugar de 6.713.782. Si el pago se carga de nuevo sin corregirla, el sobrante vuelve.

## What Changes

Corrección de datos de una factura, en plenitud-prod:

| Dato | Hoy | Corregido |
|---|---:|---:|
| `DET_COMPROBANTES_PROVEEDORES.NETO`, renglón 1 | 220.095 | 6.022.711 |
| `COMPROBANTES_PROVEEDORES.NETO` | 220.095 | 6.022.711 |
| Total de la factura (calculado) | 1.584.505 | 7.387.121 |
| `CUOTAS_PROVEEDORES.MONTO_CUOTA`, pago 1 | 1.584.505 | 7.387.121 |
| `CUOTAS_PROVEEDORES.MONTO_CUOTA`, pago 2 | 922.007 | 6.724.623 |
| `CUOTAS_PROVEEDORES.MONTO_CUOTA`, pago 3 (pendiente) | 911.166 | 6.713.782 |

Después, Plenitud vuelve a cargar el pago por 6.713.782 desde JK3.

Fuera de alcance:

- Cargar el pago por script o deshacer la reversión del 30/11.
- El asiento de la factura y los del pago y su reversión: están bien.
- La causa de que el neto se grabe mal, y la factura 0-0000-AA117539 (proveedor 15149), que tiene el mismo error: el renglón 1
  lleva `NETO` 7.081, el valor del renglón 2. Son las dos únicas facturas de 2026 con ese patrón.

## Capabilities

### New Capabilities

Ninguna. Es una corrección de datos, sin cambio de comportamiento del sistema (`skip_specs: true`).

### Modified Capabilities

Ninguna.

## Impact

- **Código / formulario afectado**: ninguno. Imputación de comprobantes de compras, pago a proveedores y la cuenta corriente del
  proveedor muestran la factura por su valor real.
- **Libro IVA Compras de abril de 2026**: si toma el neto del comprobante, la base gravada de esta factura pasa de 220.095 a
  6.022.711. El IVA (1.144.315) no cambia. Hay que avisar a la contadora de Plenitud, por si ya presentó ese período.
- **Tools MCP estructurales**: ninguna.
- **Cambios de BD**: sin cambios de esquema. En plenitud-prod se actualizan 5 filas. No se aplica nada en DESARROLLO ni se sube por
  migraciones.
- **Scripts**: `db-scripts/PLENITUD_FACTURA_FE190_T74068/otras-bases/`, 01 a 03.
- **Dependencias nuevas** en `dependencias.json`: ninguna.
