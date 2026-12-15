# Spec Delta

## MODIFIED Requirements

### Requirement: Clasificación de cada diferencia
Cada fila devuelta SHALL indicar `CLASIFICACION`, con el mismo criterio en ambas cuentas:
- `SOLO_REPORTE`: sin neto en el mayor.
- `SOLO_MAYOR`: sin filas en el reporte.
- `REDONDEO`: ambos lados presentes y diferencia absoluta de hasta 0,05.
- `IMPORTE_DISTINTO`: ambos lados presentes y diferencia mayor a 0,05.
- `NC_COMPENSADA` (solo IVA TRASLADADO, prevalece sobre las anteriores): una nota de crédito que está solo
  en el mayor y una factura del mismo cliente presente en ambos lados, cuyas diferencias suman hasta 0,05 en
  valor absoluto. Se marcan las dos filas; cada NC se empareja con una sola factura y viceversa.

#### Scenario: Diferencia de redondeo
- **WHEN** el movimiento 686010 suma 4.070,00 en el reporte y 4.069,99 en el mayor de CLIENTES CONTADO
- **THEN** se lista con `CUENTA = 'CLIENTES CONTADO'`, `CLASIFICACION = 'REDONDEO'` y `DIFERENCIA = 0.01`

#### Scenario: Movimiento solo en el mayor
- **WHEN** un movimiento de fondos del período tiene neto en CLIENTES CONTADO y no aparece en el reporte
- **THEN** se lista con `CLASIFICACION = 'SOLO_MAYOR'`, `TOTAL_REPORTE = 0` y `NETO_MAYOR` con el neto de la cuenta

#### Scenario: Nota de crédito solo en el mayor de IVA
- **WHEN** una nota de crédito de ventas del período debita la 4003, no aparece en el reporte y no hay una factura del mismo cliente que la compense
- **THEN** se lista con `CUENTA = 'IVA TRASLADADO'`, `CLASIFICACION = 'SOLO_MAYOR'` y `NETO_MAYOR` negativo

#### Scenario: Nota de crédito que compensa una factura de servicio
- **WHEN** se ejecuta `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-01', '2026-09-30')` en tepic-prod y N-0001-00004390 (cliente 253044) debita 502,41 de la 4003 mientras S-0002-00000070 del mismo cliente figura en el reporte con 502,42 menos que en el mayor
- **THEN** ambas filas se listan con `CLASIFICACION = 'NC_COMPENSADA'` y con sus diferencias sin cambios (+502,41 y -502,42); lo mismo vale para N-0001-00004407 / S-0003-00000039 y N-0001-00004408 / S-0003-00000038

#### Scenario: NC de cancelación sin factura que la compense
- **WHEN** las NC G-0001-00000040 a 45 de septiembre 2026 debitan la 4003 y no hay factura de sus clientes con la diferencia opuesta
- **THEN** siguen listándose con `CLASIFICACION = 'SOLO_MAYOR'`
