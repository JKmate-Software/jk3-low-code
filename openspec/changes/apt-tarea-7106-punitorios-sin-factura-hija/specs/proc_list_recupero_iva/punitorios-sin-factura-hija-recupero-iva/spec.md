# Spec Delta

## Purpose

Define qué informa `PROC_LIST_RECUPERO_IVA` sobre factura hija en las filas de punitorios: como los
intereses se facturan de contado y no generan factura hija, esas filas no muestran hija ni UUID.

## ADDED Requirements

### Requirement: Punitorios sin factura hija
En las filas con `TIPO = 'PUNITORIOS'`, `PROC_LIST_RECUPERO_IVA` SHALL devolver `NULL` en
`FECHA_FACTURA_HIJA`, `NRO_COMPROBANTE_FACTURA_HIJA`, `COD_TALONARIO_FACTURA_HIJA`, `UUID` y
`FECHA_TIMBRADO`, aunque la cuota de punitorio tenga cargada una factura hija en `CUOTAS`.

#### Scenario: Punitorio con hija del capital estampada
- **WHEN** se ejecuta `PROC_LIST_RECUPERO_IVA('2026-10-01', '2026-10-31')` en tepic-prod y el crédito 133576 tiene la cuota 24 con `MONTO = 0`, `PUNITORIO = 227,28` y `NRO_COMPROBANTE_FACTURA_HIJA = 'H-0009-00079044'`
- **THEN** la fila `PUNITORIOS` de ese recibo devuelve vacíos `FECHA_FACTURA_HIJA`, `NRO_COMPROBANTE_FACTURA_HIJA`, `COD_TALONARIO_FACTURA_HIJA`, `UUID` y `FECHA_TIMBRADO`

#### Scenario: Ninguna fila de punitorios con hija
- **WHEN** se filtran las filas `TIPO = 'PUNITORIOS'` de `PROC_LIST_RECUPERO_IVA('2026-10-01', '2026-10-31')`
- **THEN** ninguna tiene `NRO_COMPROBANTE_FACTURA_HIJA` ni `UUID` informados

### Requirement: Importes y demás secciones sin cambios
El cambio MUST NOT alterar la firma de `PROC_LIST_RECUPERO_IVA` (2 parámetros, 38 columnas), los importes
(`NETO`, `NO_GRAVADO`, `IVA`, `TOTAL`, `IMPORTE_TRASLADO`) de ninguna sección, ni la cantidad de filas de
CREDITOS, COMPROBANTES CONTADO, CTA CTE CONTADO y MANTENIMIENTO. En PUNITORIOS la cantidad de filas SHALL
ser igual o menor, porque la hija deja de separar filas del mismo recibo y crédito.

#### Scenario: Totales de octubre por sección
- **WHEN** se compara `PROC_LIST_RECUPERO_IVA('2026-10-01', '2026-10-31')` antes y después del cambio, agrupado por `TIPO`
- **THEN** `SUM(TOTAL)` y `SUM(IVA)` coinciden en todas las secciones; la cantidad de filas coincide salvo en PUNITORIOS, donde puede bajar

#### Scenario: Hijas del capital siguen informadas
- **WHEN** el recibo R-0002-00007602 cobra las cuotas 13 y 14 del crédito 139881 con hija H-0009-00093129
- **THEN** su fila `CREDITOS` sigue devolviendo `NRO_COMPROBANTE_FACTURA_HIJA = 'H-0009-00093129'` y su `UUID`
