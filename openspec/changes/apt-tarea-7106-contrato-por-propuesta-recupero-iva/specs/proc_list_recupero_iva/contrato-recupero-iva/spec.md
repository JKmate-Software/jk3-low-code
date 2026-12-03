# Spec Delta

## Purpose

Define de dónde toma `PROC_LIST_RECUPERO_IVA` el contrato, su fecha y la sucursal en las filas de créditos
y punitorios, para que los créditos sin contrato propio (como una cesión de derechos) muestren el contrato
de su propuesta cuando no hay ambigüedad.

## ADDED Requirements

### Requirement: Contrato por la factura del crédito
En las filas `TIPO = 'CREDITOS'` y `TIPO = 'PUNITORIOS'`, `PROC_LIST_RECUPERO_IVA` SHALL tomar
`FECHA_CONTRATO`, `NRO_CONTRATO` (legajo de la propuesta) y `SUCURSAL` del contrato cuyo comprobante es la
factura del crédito (`CREDITOS.COD_TALONARIO_FACTURA` / `NUMERO_FACTURA`), como hasta ahora.

#### Scenario: Crédito con contrato propio
- **WHEN** el crédito 139881 (factura A-0001-00139881) tiene contrato por su factura
- **THEN** sus filas `CREDITOS` de octubre 2026 devuelven el contrato, fecha y sucursal de ese contrato, igual que antes del cambio

### Requirement: Contrato por la propuesta como respaldo
Cuando no hay contrato por la factura del crédito, `PROC_LIST_RECUPERO_IVA` SHALL tomar `FECHA_CONTRATO`,
`NRO_CONTRATO` y `SUCURSAL` del contrato de `CREDITOS.COD_PROPUESTA`, solo si esa propuesta tiene
exactamente un contrato. Con ninguno o más de uno, las tres columnas SHALL quedar en NULL.

#### Scenario: Cesión de derechos con propuesta de un solo contrato
- **WHEN** se ejecuta `PROC_LIST_RECUPERO_IVA('2026-10-01', '2026-10-31')` en tepic-prod y el recibo R-0001-00016208 cobra el crédito 148531 (F-0001-00006728, `COD_PROPUESTA = 43906`)
- **THEN** su fila devuelve `NRO_CONTRATO = 43906`, `FECHA_CONTRATO = 2013-11-30` y `SUCURSAL = 'PARQUE'`

#### Scenario: Propuesta con varios contratos
- **WHEN** un crédito sin contrato por su factura tiene una propuesta con dos o más contratos
- **THEN** su fila devuelve `FECHA_CONTRATO`, `NRO_CONTRATO` y `SUCURSAL` en NULL

### Requirement: Resto del reporte sin cambios
El cambio MUST NOT alterar la firma de `PROC_LIST_RECUPERO_IVA` (2 parámetros, 38 columnas), la cantidad de
filas, los importes ni `CONDICION_VENTA` en ninguna sección.

#### Scenario: Octubre antes y después
- **WHEN** se compara `PROC_LIST_RECUPERO_IVA('2026-10-01', '2026-10-31')` antes y después del cambio, por `TIPO`
- **THEN** cantidad de filas, `SUM(TOTAL)` y `SUM(IVA)` coinciden; solo cambian contrato, fecha y sucursal de los créditos 148531 y 142303 (CRIPTA T4, propuesta 129132), y R-0001-00016208 sigue con `CONDICION_VENTA = 'COND VTA CONTADO'`
