# exportar_diot/desglose-iva-acreditable-diot Specification

## Purpose

Define cómo `PROC_EXPORTAR_DIOT` reparte el IVA acreditable de cada proveedor entre las columnas 22, 23
y 36 de la DIOT, según el tipo de IVA del comprobante y el factor que informa el usuario.

## Requirements

### Requirement: Parámetro P_FACTOR obligatorio
`PROC_EXPORTAR_DIOT` SHALL recibir `P_FACTOR NUMERIC(18,4)` como tercer parámetro de entrada (después
de `P_MES` y `P_ANIO`), sin valor por defecto. SHALL aceptar valores entre 0 y 1 inclusive, con hasta
4 decimales.

#### Scenario: Factor válido
- **WHEN** se ejecuta `SELECT * FROM PROC_EXPORTAR_DIOT(10, 2026, 0.7525)`
- **THEN** el SP devuelve los renglones del período sin error

#### Scenario: Factor nulo
- **WHEN** se ejecuta `SELECT * FROM PROC_EXPORTAR_DIOT(10, 2026, NULL)`
- **THEN** el SP levanta `EX_DIOT_FACTOR_INVALIDO` y no devuelve renglones

#### Scenario: Factor fuera de rango
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT` con `P_FACTOR` = 1.5 o -0.1
- **THEN** el SP levanta `EX_DIOT_FACTOR_INVALIDO`

#### Scenario: Llamada con dos parámetros
- **WHEN** se ejecuta `SELECT * FROM PROC_EXPORTAR_DIOT(10, 2026)`
- **THEN** Firebird rechaza la llamada por cantidad de parámetros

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

### Requirement: Columnas de IVA con 2 decimales
Las columnas de salida `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36` de `PROC_EXPORTAR_DIOT` SHALL ser
`NUMERIC(18,2)`. El resto de las columnas de salida conserva su nombre, orden y tipo.

#### Scenario: Tipo de las columnas
- **WHEN** se consulta `RDB$PROCEDURE_PARAMETERS` de `PROC_EXPORTAR_DIOT`
- **THEN** `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36` son `NUMERIC(18,2)` y las otras 51 columnas de salida no cambian

### Requirement: Webservice con P_FACTOR
El webservice `PROC_EXPORTAR_DIOT` (`COD_METODO_WEBSERVICE` 111741881) de tepic SHALL declarar el
parámetro `P_FACTOR` de tipo `Numeric` y pasarlo como tercer argumento al SP.

#### Scenario: Llamada desde el webservice
- **WHEN** se invoca el webservice con `P_MES`, `P_ANIO` y `P_FACTOR`
- **THEN** devuelve el mismo resultado que `SELECT * FROM PROC_EXPORTAR_DIOT(:P_MES, :P_ANIO, :P_FACTOR)`
