# recargo-vencimiento-cupon Specification

## Purpose

Define cómo `PROC_CONSULTA_DEUDA_CONFIG`, la consulta de deuda de `abm/imputyfacturacion`, aplica el recargo de los vencimientos (`VENCIMIENTOS_COMPROBANTES`) de un cupón emitido al calcular `PUNITORIO` y `CALC_PUNITORIO` de cada cuota.

## Requirements

### Requirement: Recargo una vez por cupón
Cuando el cupón de la cuota (`COD_TALONARIO_EMISION` + `NRO_COMPROBANTE_EMISION`) tiene vencimientos vigentes en `VENCIMIENTOS_COMPROBANTES`, `PROC_CONSULTA_DEUDA_CONFIG` SHALL devolver el recargo del vencimiento vigente en `CALC_PUNITORIO` solo en la primera cuota no anulada del cupón (menor `CUOTA`/`PAGO`, pagada o no), con `CALC_PUNITORIO = 0` en las demás cuotas del cupón y `PUNITORIO = 0` en todas.

#### Scenario: Cupón de dos cuotas con recargo 1000
- **WHEN** se consulta la deuda de un cupón con dos cuotas impagas cuyo vencimiento vigente tiene `RECARGO` 1000
- **THEN** la primera cuota devuelve `CALC_PUNITORIO` 1000, la segunda 0, y `PROC_CONSULTA_DEUDA_AGRUP_SEMI` suma 1000 de recargo para el cupón

#### Scenario: Primera cuota ya pagada
- **WHEN** la primera cuota del cupón ya está pagada y se consulta la deuda de la segunda
- **THEN** la segunda cuota devuelve `CALC_PUNITORIO` 0

### Requirement: Vencimiento vigente
El vencimiento vigente SHALL ser el primero de `VENCIMIENTOS_COMPROBANTES` del cupón con `FECHA_VENCIMIENTO >= FECHA_COTIZA`, y su recargo SHALL aplicarse aunque sea 0.

#### Scenario: Cobro el día del vencimiento
- **WHEN** el cupón tiene vencimientos 10/12 (recargo 0), 20/12 (recargo 1000) y 30/12 (recargo 2000) y `FECHA_COTIZA` es 20/12
- **THEN** la primera cuota del cupón devuelve `CALC_PUNITORIO` 1000

#### Scenario: Primer vencimiento sin recargo
- **WHEN** `FECHA_COTIZA` es 05/12 con esos mismos vencimientos
- **THEN** todas las cuotas del cupón devuelven `CALC_PUNITORIO` 0, sin interés por mora

### Requirement: Después del último vencimiento
Si ya pasaron todos los vencimientos del cupón, o la cuota no está en un cupón con vencimientos, `PROC_CONSULTA_DEUDA_CONFIG` SHALL devolver para cada cuota el `PUNITORIO` grabado y el interés por mora calculado con `PROC_CALCULAR_PUNITORIO`, como antes del cambio.

#### Scenario: Cobro después del último vencimiento
- **WHEN** `FECHA_COTIZA` es 31/12 con vencimientos hasta el 30/12
- **THEN** cada cuota devuelve su `PUNITORIO` grabado y `CALC_PUNITORIO` según `INTERES_MORA` y los días de atraso
