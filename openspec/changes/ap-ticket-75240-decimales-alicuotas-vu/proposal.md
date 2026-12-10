**Tarea JKmate:** #7133 -- Analizar cálculo de impuesto en boletas de honorarios (Factura Proveedor) que no impacta en el asiento - Valles Unidos
**Ticket JKmate:** #75240 -- INGRESO DE BOLETAS DE HONORARIOS VU y PF

# Proposal

## Why

Valles Unidos trabaja sin decimales (`DECIM_COMP` = 0, `DECIM_CONT` = 0 y precompilador `FACT_SIN_DECIMAL`).
Revisando su base después del change `ap-ticket-75240-impuesto-alicuotas-semi` (migración `codScript` 99)
aparecieron dos diferencias con DESARROLLO que meten centavos en sus comprobantes de proveedor:

- `JKMT_TOTAL_IMPORTE_ART_PROV_NET` (cálculo de la línea desde el neto) redondea con 2 decimales fijos,
  salvo con `PRJ_TEPIC`. La versión de VU, y la de los demás clientes revisados, usa
  `PROC_GET_CANT_DECIMALES_COMPRAS`. Además, su ajuste de redondeo sobre el IVA corre aunque no haya
  decimales y vuelve a sumar los centavos. Si la migración 99 llega a VU así, una línea cargada desde el
  neto queda con IVA/impuesto con centavos (p. ej. 19% de 1.234 = 234,46) y esos centavos pasan a las
  alícuotas, a la cabecera y al asiento.
- `PROC_GUARDAR_SEMI_COMPPROVEEDOR` de VU grababa `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE` con
  `ROUND(COALESCE(MONTO_IVA, 0), CANT_DECIMALES)` (`PROC_GET_CANT_DECIMALES`). DESARROLLO no lo tenía y,
  con la migración del change 74481, producción de VU también lo perdió: hoy las alícuotas editadas en
  "Editar alícuotas" (base × porcentaje / 100) se graban con decimales.

## What Changes

- `JKMT_TOTAL_IMPORTE_ART_PROV_NET`: `CANT_DECIMALES` sale de `PROC_GET_CANT_DECIMALES_COMPRAS` (con
  `PRJ_TEPIC`, de `PROC_GET_CANT_DECIMALES`, como hoy), y el ajuste de redondeo sobre el `IVA` solo corre
  con `CANT_DECIMALES > 0`, igual que `JKMT_TOTAL_IMPORTE_ART_PROV`. Misma firma.
- `PROC_GUARDAR_SEMI_COMPPROVEEDOR`: el `IMPORTE` de `DET_COMPROBANTES_PROV_ALICUOTAS` se graba redondeado
  a `PROC_GET_CANT_DECIMALES`. Solo las alícuotas: la cabecera (`COMPROBANTES_PROVEEDORES`) y el detalle se
  copian como hoy (decisión del desarrollador). Misma firma.

## Capabilities

### New Capabilities

### Modified Capabilities
- `ordenescompra/alicuotas-factura-proveedor`: se agregan los decimales del cálculo desde el neto y el
  redondeo del importe de las alícuotas al grabar.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1002011537-ordenescompra` (`abm/ordenescompra`), sin
  cambios de estructura ni de eventos. Consumidores (`JKMT_DONDE_SE_USA`, 2026-12-10):
  - `JKMT_TOTAL_IMPORTE_ART_PROV_NET` (webservice homónimo): `abm/ordenescompra`, `abm/generar_orden_compra`
    y `abm/recepcion_mercaderia` (`FORM_SCRIPTS`) — riesgo **MEDIO** (misma firma, cambia la lógica). Con
    `DECIM_COMP` = 2 (DESARROLLO, Honduras, Tepic, Colombia) el resultado no cambia; con 0 (VU, Plenitud)
    deja de redondear a 2.
  - `PROC_GUARDAR_SEMI_COMPPROVEEDOR` (webservice `guardarSemiComprteProv`): `abm/ordenescompra`
    (`FORM_SCRIPTS`, `grabarFacturaProveedor`) — riesgo **MEDIO** (misma firma, cambia la lógica).
  - Sin consumidores Delphi de ninguno de los dos.
- **Tools MCP para el cambio estructural**: ninguna (solo SPs).
- **Cambios de BD** (sin cambios de esquema; dos `CREATE OR ALTER` de procedures existentes):
  - `db-scripts/ordenescompra/pendientes/01-PROC_GUARDAR_SEMI_COMPPROVEEDOR.sql`
  - `db-scripts/ordenescompra/pendientes/02-JKMT_TOTAL_IMPORTE_ART_PROV_NET.sql`
  - Respaldos en `db-scripts/ordenescompra/rollback/` (task 1.1).
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Despliegue**: la migración de este change tiene que llegar a VU junto con (o antes que) la 99. Bases
  sin `PROC_GET_CANT_DECIMALES_COMPRAS` (p. ej. Talisman) no pueden recibir ni la 99 ni esta.
