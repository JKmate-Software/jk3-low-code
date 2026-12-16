**Tarea JKmate:** #7277 -- Plenitud: listado Excel de terceros con documento distinto entre comprobante, movimiento de fondo y asiento
**Ticket JKmate:** #75757 -- Conciliación de cartera de clientes vs. balance de prueba por tercero

# Proposal

## Why

El Balance por tercero agrupa por `DET_ASIENTOS.NRO_DOCUMENTO_CALC`. Cuando ese documento no es el del comprobante o el del
cliente del movimiento de fondo, la deuda queda en un número y el cobro en otro, y los dos salen como diferencia en la
conciliación de la cuenta 13050501 (`COD_CUENTA` 4057). Solo la contadora (Sandra Garro) puede decir cuál es el número
correcto, y para eso necesita la lista completa.

Medido en plenitud-prod el 16/12/2026, cuenta 13050501:

| Cruce | Alcance | Líneas | Documentos en el asiento | Importe |
|---|---|---:|---:|---:|
| Comprobante contra su asiento | asientos de 2026 | 100 | - | 78.425.389 (neto) |
| Comprobante contra su asiento | asientos de 2025 | 222 | 57 | 93.964.748 (neto) |
| Cliente del movimiento contra su asiento | asientos de 2026 | 250 | 125 | 62.614.515 (haber menos debe) |
| Asiento del recibo contra asiento de la factura, cuotas periódicas | movimientos de 2026 | 362 cuotas | 109 | 14.922.540 |
| Asiento del recibo contra asiento de la factura, créditos | movimientos de 2026 | 15 cuotas | 3 | 4.459.216 |

Los cruces se superponen (un mismo recibo puede salir en dos), así que no se suman.

## What Changes

- Consultas de solo lectura en plenitud-prod que detectan los casos con los tres cruces del cuadro.
- Un Excel para Sandra, con datos al día en que se genere:
  - **Casos**: una fila por caso, con nombre, documento en el cliente, en el comprobante, en el movimiento de fondo y en
    el asiento, comprobantes y fechas, importe en la 13050501, tipo de diferencia y la columna vacía "Documento correcto".
  - **Resumen**: cantidad de casos e importe por tipo de diferencia.
  - **Detalle**: los comprobantes y recibos de cada caso, uno por fila.
- Un documento de análisis con las consultas, las reglas de clasificación y los totales.

Fuera de alcance:

- Corregir los documentos. Se hace en otro change, con la respuesta de Sandra y el estado previo guardado.
- Cambios en formularios o SPs, incluido el origen de la diferencia al contabilizar.
- Protección Plenitud LLC (cuenta 13051001).
- Movimientos sin cliente (nómina y deducciones de compras: 5.730 líneas en 2026). No hay documento de cliente contra el
  cual comparar. Entran solo si pagan una cuota cuya factura está en el asiento con otro documento.

## Capabilities

### New Capabilities

Ninguna. Es un análisis de datos, sin cambio de comportamiento del sistema (`skip_specs: true`).

### Modified Capabilities

Ninguna.

## Impact

- **Código / formulario afectado**: ninguno.
- **Tools MCP estructurales**: ninguna.
- **Cambios de BD**: ninguno. Solo `SELECT` en plenitud-prod, por `firebird-clientes` con `base: "plenitud-prod"`. No hay
  scripts en `db-scripts/`.
- **Dependencias nuevas** en `dependencias.json`: ninguna.
- **Entregables**:
  - `workspace/Plenitud/tarea-7277/terceros-documento-distinto-<AAAAMMDD>.xlsx`. Tiene nombres y documentos de personas:
    queda en `workspace/`, que no se versiona.
  - `docs/explorations/7277-terceros-documento-distinto.md`, con totales y consultas. De los terceros solo cita los casos
    que ya están en la tarea.
