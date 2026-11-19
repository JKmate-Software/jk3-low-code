# Proposal

## Why

En la facturación de contratos SS (convenios), cada cuota periódica se reparte entre los servicios
que la componen y ese reparto genera importes con 3 decimales que además no suman la cuota. Caso real
en Plenitud (`plenitud-prod`), lote del 10/11/2026 del usuario 1012, talonario 54:

- `M-0012-00765997`: 12 cuotas enteras que suman 238.055; el detalle suma 238.054,979
  (ELITEEXE 171.754,985 + PLENIPET 66.299,994). El crédito queda en 178.541,23 y la factura en
  178.540,99.
- `M-0012-00766016`: mismo patrón (detalle 414.999,923 contra cuotas enteras).
- 224 de los 434 comprobantes del lote tienen más de 2 decimales.

La causa está en `LIST_DET_CONTRATOS_SS_XSERV`: calcula un coeficiente `NUMERIC(8,6)` (trunca) y
devuelve `IMPORTE_CONFIG * COEFICIENTE` en `NUMERIC(18,3)` sin redondear, igual para el descuento.

## What Changes

- `LIST_DET_CONTRATOS_SS_XSERV` devuelve `IMPORTE` y `DESCUENTO_APLICADO` por servicio redondeados a
  2 decimales, calculados sin el coeficiente intermedio truncado.
- La diferencia de redondeo de cada configuración (cuota) se asigna al servicio de mayor importe
  configurado (a igualdad, mayor `COD_SERVICIO`), de modo que la suma por servicio sea exactamente el importe y el descuento de la
  cuota redondeados a 2 decimales.
- Misma firma (parámetros y columnas de salida): no cambia ningún consumidor.
- Fuera de alcance: corregir comprobantes ya emitidos; el desdoble neto/IVA que hace
  `PROC_INSERT_DETALLE_COMPROBANTE` y el total de cabecera de `PROC_ACT_TOTAL_COMPRO_DE_DET`.

## Capabilities

### New Capabilities
- `facturacion_contratos_ss_convenios/reparto-cuota-por-servicio`: cómo se reparte el importe y el
  descuento de cada cuota periódica entre sus servicios al facturar contratos SS.

### Modified Capabilities
- (ninguna)

## Impact

- **Código/formulario afectado**: ninguno en JS. El SP lo usan, vía `LIST_DET_TOTAL_CONTRATOS_SS`:
  - `PROC_FACT_CONVENIO_CONTRATOS_SS` → webservice `PROC_FACT_CONVENIO_CONTRATOS_SS` →
    `abm/facturacion_contratos_ss_convenios` (`BTN_GENERAR_FACTURA_CLICK`) — **riesgo MEDIO**: solo
    cambia la lógica interna, misma firma.
  - `PROC_GENERA_FACT_CONTRATOS_SS` → webservices `GenerarFactContratosSS`/`generarFactContratosSS` →
    `abm/no_usar_facturacion_contratos_ss` (`BTNVERREPORTE_CLICK`) — **riesgo MEDIO**, mismo motivo
    (formulario marcado como no usar).
  - `JKMT_DONDE_SE_USA('LIST_DET_CONTRATOS_SS_XSERV')` no devuelve consumidores directos; en
    `RDB$DEPENDENCIES` el único dependiente es `LIST_DET_TOTAL_CONTRATOS_SS`.
- **Tools MCP**: ninguna (sin cambios estructurales de formulario).
- **BD**: `CREATE OR ALTER PROCEDURE LIST_DET_CONTRATOS_SS_XSERV` (sin cambios de esquema). Script en
  `db-scripts/facturacion_contratos_ss_convenios/pendientes/01-list_det_contratos_ss_xserv-redondeo.sql`,
  rollback en `db-scripts/facturacion_contratos_ss_convenios/rollback/`.
- **Dependencias**: ninguna nueva en `dependencias.json`.
