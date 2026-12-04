# Spec Delta

## MODIFIED Requirements

### Requirement: IVA identificado en la columna 22
Por proveedor, la columna 22 (`IVA_ACREDITABLE_16`) SHALL ser la suma de `IMPORTE_IVA` de los renglones
de `PROC_EXPORTAR_DIOT_BORRADOR` con `IVA_NO_COMPUTABLE` = 0 cuyo `TIPO_IVA` no sea `IVA NO IDENTIFICADO
ACREDITABLE`, redondeada a 2 decimales. Se mantiene la regla vigente: vale 0 si `VALOR_TOTAL_ACTOS_16` no
es mayor a 0. El IVA de los renglones con `IVA_NO_COMPUTABLE` = 1 va a la columna 37 (No Deducibles,
`exportar_diot/iva-no-acreditable-diot`) o a la 38 (construcción, `exportar_diot/comprobante-construccion-diot`).

#### Scenario: Proveedor solo con IVA identificado
- **WHEN** un proveedor tiene renglones con `TIPO_IVA` = 'IVA IDENTIFICADO ACREDITABLE' por un IVA total de 1600.456, todos con `IVA_NO_COMPUTABLE` = 0
- **THEN** `IVA_ACREDITABLE_16` = 1600.46, `P_COL_23` = 0 y `P_COL_36` = 0

#### Scenario: IVA sin tipo informado
- **WHEN** un renglón con IVA tiene `TIPO_IVA` nulo e `IVA_NO_COMPUTABLE` = 0
- **THEN** su IVA suma en `IVA_ACREDITABLE_16`, como hasta ahora

#### Scenario: IVA identificado de un No Deducible
- **WHEN** un proveedor tiene 500.00 de IVA identificado de comprobantes con `IVA_NO_COMPUTABLE` = 0 y 80.00 de IVA de un comprobante 10940
- **THEN** `IVA_ACREDITABLE_16` = 500.00 y los 80.00 van a `P_COL_37`

### Requirement: IVA no identificado repartido entre las columnas 23 y 36
Por proveedor, con N = suma de `IMPORTE_IVA` de los renglones con `IVA_NO_COMPUTABLE` = 0 cuyo `TIPO_IVA`
sea `IVA NO IDENTIFICADO ACREDITABLE`: `P_COL_23` SHALL ser `ROUND(N * P_FACTOR, 2)` y `P_COL_36` SHALL ser
`ROUND(N, 2) - P_COL_23`. Así `P_COL_23 + P_COL_36` siempre da `ROUND(N, 2)`. Rige la misma condición de
`VALOR_TOTAL_ACTOS_16` > 0 que para la columna 22.

#### Scenario: Reparto con factor
- **WHEN** un proveedor tiene IVA no identificado N = 1000.00 y `P_FACTOR` = 0.7525
- **THEN** `P_COL_23` = 752.50 y `P_COL_36` = 247.50

#### Scenario: Redondeo sin pérdida
- **WHEN** N = 100.005 y `P_FACTOR` = 0.3333
- **THEN** `P_COL_23` = 33.33, `P_COL_36` = 66.68 y la suma da `ROUND(N, 2)` = 100.01

#### Scenario: Proveedor con ambos tipos de IVA
- **WHEN** un proveedor tiene 500.00 de IVA identificado y 300.00 de IVA no identificado, con `P_FACTOR` = 1
- **THEN** `IVA_ACREDITABLE_16` = 500.00, `P_COL_23` = 300.00 y `P_COL_36` = 0

#### Scenario: IVA no identificado de un No Deducible fuera del reparto
- **WHEN** un proveedor tiene 300.00 de IVA no identificado de comprobantes con `IVA_NO_COMPUTABLE` = 0 y 147.80 de IVA no identificado de un comprobante 10731, con `P_FACTOR` = 1
- **THEN** `P_COL_23` = 300.00, `P_COL_36` = 0 y los 147.80 van a `P_COL_37`
