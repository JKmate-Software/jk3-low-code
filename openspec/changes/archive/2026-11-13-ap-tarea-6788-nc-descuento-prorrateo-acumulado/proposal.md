**Tarea JKmate:** #6788 -- Corregir prorrateo de descuento en NC: posible importe negativo en la última línea (PRV_INS_DET_NC_DESC_PRORR)

# Proposal

## Why

`PRV_INS_DET_NC_DESC_PRORR` (change `ap-tarea-6768-nc-descuento-prorrateo-conceptos`) reparte el descuento de la NC
de Imputación y Facturación redondeando cada línea por separado, y la última (mayor `ORDEN`) recibe la diferencia.
Si los redondeos anteriores superan el total, esa diferencia da negativa y `IF (IMPORTE_LINEA <> 0)` la deja pasar:
`PROC_INSERT_DETALLE_COMPROBANTE` inserta en la NC una línea con importe, IVA y neto negativos. Ejemplo: conceptos de
33, 33, 33 y 1 (en ese orden) con descuento 0,17 → 0,06 + 0,06 + 0,06 y **-0,01**.

El SP ya está en tepic-prod con esta versión (sin líneas negativas en NC desde el 10/11/2026, pero alcanza con una
factura cuyo último concepto sea chico). Lo marcó con riesgo ALTO el análisis del VCS del 12/11/2026.

## What Changes

- `PRV_INS_DET_NC_DESC_PRORR` reparte con **acumulado ideal redondeado**: cada línea es la diferencia entre el
  acumulado exacto redondeado a 2 decimales hasta esa línea y el de la línea anterior. Ninguna línea puede quedar
  negativa y la suma sigue cerrando exacta con el descuento.
- El filtro de inserción pasa de `IMPORTE_LINEA <> 0` a `IMPORTE_LINEA > 0`, como resguardo.
- Misma firma. El SP sigue sin `RETURNS` ni contrato `RESULTADO`/`MENSAJE_ERROR` (decisión del desarrollador):
  `EX_NC_DESC_SIN_CONCEPTOS` y los errores de `PROC_INSERT_DETALLE_COMPROBANTE` se propagan al llamador.
- Fuera de alcance: `PROC_INSERT_DETALLE_COMPROBANTE` (copia textual de tepic-prod, compartida por el circuito de
  facturación), el pago parcial con descuento (change `ap-tarea-6768-pago-parcial-descuento`) y la revisión de NC
  ya emitidas.

## Capabilities

### New Capabilities

_Ninguna._

### Modified Capabilities

- `imputyfacturacion/nc-descuento-prorrateo-conceptos`: el requisito "Redondeo absorbido por la última línea" pasa a
  exigir que ninguna línea de la NC sea negativa, con el reparto por acumulado redondeado.

## Impact

- **Código / formulario**: `abm/imputyfacturacion` (proceso 1111111704) sin cambios en el formulario ni en sus
  eventos. Solo cambia la lógica interna del SP.
- **Tools MCP de estructura**: ninguna.
- **BD**: `CREATE OR ALTER PROCEDURE PRV_INS_DET_NC_DESC_PRORR`, misma firma
  (`db-scripts/imputyfacturacion/pendientes/prorrateo-acumulado-PRV_INS_DET_NC_DESC_PRORR.sql`, con rollback). Sin cambios
  de esquema.
- **Consumidores** (`RDB$DEPENDENCIES` y `JKMT_DONDE_SE_USA`):
  - `PROC_PROCESAR_PAGOS_YF_GENNC` (riesgo MEDIO): único llamador; cambia solo la lógica interna, misma firma.
  - `JKMT_DONDE_SE_USA('PRV_INS_DET_NC_DESC_PRORR', …)` no devuelve webservices, eventos, browsers ni reportes.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Bases**: después de DESARROLLO, se lleva a tepic-prod (y Plenitud) por el repositorio central de migraciones.
