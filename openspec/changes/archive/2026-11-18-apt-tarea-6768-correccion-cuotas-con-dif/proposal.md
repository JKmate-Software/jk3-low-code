**Tarea JKmate:** #6768 -- Revisar prorrateo del descuento entre conceptos en NC por descuento de Imputación y Facturación (abm/imputyfacturacion)

# Proposal

## Why

Antes del change `ap-tarea-6768-pago-parcial-descuento` (archivado el 2026-11-17), `PROC_PROCESAR_PAGOS_YF`
partía mal la cuota de un crédito cuando se pagaba en parte con descuento: el pago saldado quedaba corto en X y el
pago pendiente, largo en la misma X. El SP ya está corregido en tepic-prod (mismo hash que tepic-dev, verificado
el 2026-11-17), pero los recibos ya emitidos siguen descuadrados: `LIST_FACTHIJAS_A_GENERAR` los muestra como
"Con Dif" en Generar facturas hijas (`abm/generar_facturas_hijas`) y no se pueden facturar. Además, el cliente
figura debiendo X de más en la cuota.

El análisis de tepic-prod (`docs/explorations/tarea-6768-con-dif-facturas-hijas-analisis.md`) encontró 93 recibos
"Con Dif" desde el 2026-11-06. 85 son casos simples: una sola cuota mal partida, el pago pendiente sigue impago y
la diferencia del recibo coincide con la X calculada.

## What Changes

- Corrección de datos en tepic-prod de esas 85 cuotas. En cada una se pasa X (la diferencia del recibo) del pago
  pendiente al pago saldado, en `CUOTAS.MONTO` y `CUOTAS.CAPITAL`. `TOTAL` es calculado.
  - El recibo pasa a cuadrar con lo imputado y aparece en Generar facturas hijas como facturable.
  - La cuota sigue sumando lo mismo; el pendiente baja en X (el cliente debe X menos).
- Verificación antes y después con la consulta de detección del análisis.
- **Fuera de alcance** (los analiza otra persona):
  - Grupo 1: el pendiente ya se cobró con otro recibo (5 recibos).
  - Grupo 2: el pendiente ya se cobró y tiene factura hija emitida (2 recibos).
  - Grupo 3: cuotas mal partidas cuyo recibo cuadra.
  - Grupo 4: recibo 718011, con la diferencia al revés (otra causa).
  - Cuotas periódicas con `GENERA_NOTA_CRED = 1` y la base de Plenitud.

## Capabilities

### New Capabilities
- `generar_facturas_hijas/cuadre-recibo-cuotas`: un recibo de cobro de cuotas de crédito con pago parcial y
  descuento cuadra con lo imputado (pagos de cuota y NC), así que Generar facturas hijas lo lista como facturable.

### Modified Capabilities
- Ninguna.

## Impact

- **Formulario**: `abm/generar_facturas_hijas` (proceso 111741444), solo como síntoma: deja de mostrar como
  "Con Dif" los 85 recibos corregidos. Sin cambios de estructura, eventos ni tools MCP de formulario.
- **BD**: sin cambios de esquema. Corrección de datos (`UPDATE` de 170 filas de `CUOTAS`) en **tepic-prod**:
  - Script: `db-scripts/generar_facturas_hijas/pendientes/correccion-cuotas-con-dif.sql` (dos lotes atómicos).
  - Respaldo: `db-scripts/generar_facturas_hijas/rollback/correccion-cuotas-con-dif-rollback.sql`.
  - Lo aplica el desarrollador a mano: los scripts de `db-scripts/` no los ejecuta el agente en una base de
    cliente. Al ser DML, no pasa por el repositorio central de migraciones.
- **Objetos existentes modificados**: ninguno (sin SPs, webservices, browsers ni reportes). No aplica
  `JKMT_DONDE_SE_USA`.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Predecesor**: `openspec/changes/archive/2026-11-17-ap-tarea-6768-pago-parcial-descuento` (corrección del SP).
