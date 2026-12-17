**Tarea JKmate:** #7277 -- Plenitud: listado Excel de terceros con documento distinto entre comprobante, movimiento de fondo y asiento
**Ticket JKmate:** #75757 -- Conciliación de cartera de clientes vs. balance de prueba por tercero

# Proposal

## Why

Sandra Garro revisó el Excel de `ap-tarea-7277-terceros-documento-distinto` y definió el criterio: los comprobantes de 2025
quedan como están, y en los de 2026 los asientos y movimientos de fondos tienen que llevar el documento de la factura,
porque es el que se presentó a la DIAN. Hoy esas líneas tienen otro documento, y la deuda y el cobro quedan en terceros
distintos del Balance por tercero.

## What Changes

Corrección de datos en plenitud-prod: documento y nombre del tercero, tomados de la factura. Medido el 16/12/2026, con corte
a esa misma fecha (la del Excel):

| Qué se corrige | Comprobantes | Líneas | 13050501 debe | 13050501 haber |
|---|---:|---:|---:|---:|
| Asientos de facturas | 95 | 280 | 76.987.014 | 0 |
| Asientos de recibos | 272 | 278 | 311.500 | 73.242.603 |
| Detalle de movimientos de fondos | 45 | 85 | - | - |

El plan inicial tenía 3 recibos más (9 líneas). Se aplicaron y se revirtieron el mismo día: ver la última exclusión.

- En los asientos de facturas se corrigen también las líneas de ingresos e IVA que tienen el mismo documento equivocado.
- En los otros 227 recibos el movimiento ya tiene el documento de la factura; solo está mal el asiento.
- No cambian importes, cuentas ni fechas. El saldo total de la 13050501 queda igual.
- Antes de escribir se guarda el valor anterior de cada línea, para revisar el plan y poder revertir.

Casos que quedan afuera, confirmados por el desarrollador el 16/12/2026:

| Caso | Comprobantes | Motivo |
|---|---|---|
| Recibos de 2026 que pagan comprobantes de 2025 | R-1012-00014390, 00014429, 00019876 y 00022497 | La deuda de 2025 queda con el documento viejo; si se cambia el cobro, se separan |
| Factura de 2026 pagada con uno de esos recibos | M-0012-00526857 | Va junto con R-1012-00014390. Además no tiene CUFE |
| Facturas con documento "0" | M-0012-00540467 y 00541512 | No es un documento |
| Facturas con una letra al final del documento | M-0012-00671323 (y su recibo R-1012-00023411) y 00671475 | Parece provisorio: falta el número correcto |
| Recibo del 01/01/2026 | X-0010-00176321 | Período cerrado |
| Recibos que pagan dos facturas de documentos distintos | X-0010-00317722, R-1012-00019053 y X-0010-00283363 | El documento que tenían era el de la primera factura, por el mismo importe. Detectado al comparar el control; revertidos con el script 06 |

Fuera de alcance:

- Comprobantes de 2025, por decisión de Sandra. También los recibos de 2025 que pagaron por adelantado facturas de 2026.
- Comprobantes de 2026 sin documento cargado: no hay documento de la factura para comparar.
- El maestro de clientes y Cuentas por Cobrar (ver el primer riesgo de design.md).
- El origen del problema: el asiento toma el documento del cliente, no el de la factura. Los casos nuevos van a seguir
  apareciendo hasta que se corrija.

## Capabilities

### New Capabilities

Ninguna. Es una corrección de datos, sin cambio de comportamiento del sistema (`skip_specs: true`).

### Modified Capabilities

Ninguna.

## Impact

- **Código / formulario afectado**: ninguno. Cambia lo que muestran los informes que agrupan por documento del asiento:
  Balance por tercero, auxiliares por tercero y el control de informes contables.
- **Tools MCP estructurales**: ninguna.
- **Cambios de BD**: sin cambios de esquema del sistema. En plenitud-prod se actualizan `DET_ASIENTOS`
  (`NRO_DOCUMENTO_CALC`, `TERCERO`) y `DET_MOVIMIENTOS_FONDOS` (`NRO_DOCUMENTO`, `TERCERO`), y se crean dos tablas y una
  excepción temporales `TMP_75757_*`. No se aplica nada en DESARROLLO ni se sube por migraciones.
- **Scripts**: `db-scripts/PLENITUD_TERCEROS_DOC_T7277/otras-bases/`, numerados 01 a 06.
- **Dependencias nuevas** en `dependencias.json`: ninguna.
- **Informes ya presentados**: si Plenitud ya presentó información por tercero de 2026 (exógena, certificados), los números
  por documento van a cambiar. Lo tiene que tener en cuenta la contadora.
