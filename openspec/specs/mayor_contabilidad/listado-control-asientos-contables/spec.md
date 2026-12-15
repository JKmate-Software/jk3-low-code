# listado-control-asientos-contables Specification

## Purpose

Define el contrato de salida de `PROC_LIST_CONTROL_ASI_CONTABLE`, el listado de control de asientos
contables que consume el formulario `mayor_contabilidad` (Libro Mayor): qué filas devuelve y qué
columnas informa por cada renglón de asiento.

## Requirements

### Requirement: Número de documento soporte del comprobante de proveedor

`PROC_LIST_CONTROL_ASI_CONTABLE` SHALL devolver la columna de salida `NRO_DOCUMENTO_SOPORTE`
(`INTEGER`). Su valor es `COMPROBANTES_PROVEEDORES.NRO_DOCUMENTO_SOPORTE` del comprobante referido
por `ASIENTOS_MODULOS.COD_COMPROBANTE_PROVEEDOR` del asiento. Si el asiento no tiene comprobante de
proveedor asociado, la columna MUST ser `NULL`.

#### Scenario: Asiento generado por un comprobante de proveedor

- **WHEN** se ejecuta `SELECT * FROM PROC_LIST_CONTROL_ASI_CONTABLE(...)` con un rango de fechas
  que incluye un asiento cuyo `ASIENTOS_MODULOS.COD_COMPROBANTE_PROVEEDOR` apunta a un registro de
  `COMPROBANTES_PROVEEDORES` con `NRO_DOCUMENTO_SOPORTE` cargado
- **THEN** todas las filas de ese asiento (`COD_ASIENTO`) traen en `NRO_DOCUMENTO_SOPORTE` el mismo
  valor que `COMPROBANTES_PROVEEDORES.NRO_DOCUMENTO_SOPORTE`

#### Scenario: Asiento de otro origen

- **WHEN** el asiento no tiene fila en `ASIENTOS_MODULOS` o su `COD_COMPROBANTE_PROVEEDOR` es `NULL`
  (por ejemplo, un asiento de `MOVIMIENTOS_FONDOS` o uno manual)
- **THEN** sus filas traen `NRO_DOCUMENTO_SOPORTE` en `NULL`

#### Scenario: Filtro por tercero

- **WHEN** se ejecuta el SP con `COD_PROVEEDOR` informado (rama `CUIT_TERCERO IS NOT NULL`)
- **THEN** `NRO_DOCUMENTO_SOPORTE` se completa con la misma regla que sin filtro de tercero

### Requirement: Una fila por renglón de asiento y centro de costo

`PROC_LIST_CONTROL_ASI_CONTABLE` SHALL devolver, por cada renglón de `DET_ASIENTOS` del ejercicio
(`COD_DATO_EJERCICIO`), del rango `FECHA_DESDE`–`FECHA_HASTA` y de las cuentas del filtro, una fila
por centro de costo y sucursal imputados en `IMPUTACIONES_DET_ASIENTOS`. Si queda importe sin
imputar, SHALL devolver una fila más con ese saldo y `COD_CENTRO_COSTO`/`COD_SUCURSAL` en `NULL`.
MUST NOT agrupar renglones distintos del mismo asiento y cuenta.

#### Scenario: Dos renglones de la misma cuenta en un asiento

- **WHEN** un asiento tiene dos renglones de `DET_ASIENTOS` con el mismo `COD_CUENTA` y distinto
  `ITEM`, sin imputaciones de centro de costo
- **THEN** el SP devuelve dos filas, una por renglón, cada una con su `DEBE`/`HABER`

#### Scenario: Renglón imputado parcialmente

- **WHEN** un renglón con `DEBE` = 1000 tiene imputados 600 a un centro de costo en
  `IMPUTACIONES_DET_ASIENTOS`
- **THEN** el SP devuelve una fila con `DEBE` = 600 y ese `COD_CENTRO_COSTO`, y otra con `DEBE` = 400
  y `COD_CENTRO_COSTO` en `NULL`

### Requirement: Origen de tercero y número de comprobante

`PROC_LIST_CONTROL_ASI_CONTABLE` SHALL tomar `CLIENTE_PROVEEDOR` de `DET_ASIENTOS.TERCERO`, `CUIT` de
`DET_ASIENTOS.NRO_DOCUMENTO_CALC` y `NRO_COMPROBANTE` de `DET_ASIENTOS.NRO_COMPROBANTE` del renglón.
No busca esos datos en `CLIENTES`, `PROVEEDORES`, `EMPLEADOS`, `ASIENTOS_MODULOS` ni
`MOVIMIENTOS_FONDOS`.

#### Scenario: Renglón con tercero cargado

- **WHEN** un renglón de `DET_ASIENTOS` tiene `TERCERO` = 'PROVEEDOR SA' y `NRO_COMPROBANTE` =
  '0001-00000123'
- **THEN** su fila trae `CLIENTE_PROVEEDOR` = 'PROVEEDOR SA' y `NRO_COMPROBANTE` = '0001-00000123'

#### Scenario: Renglón sin tercero cargado

- **WHEN** un renglón tiene `DET_ASIENTOS.TERCERO` y `DET_ASIENTOS.NRO_COMPROBANTE` en `NULL` (caso
  de todos los renglones de DESARROLLO hoy)
- **THEN** su fila trae `CLIENTE_PROVEEDOR` y `NRO_COMPROBANTE` en `NULL`, y el resto de las columnas
  con su valor

### Requirement: Datos del centro de costo y comportamiento de la cuenta

`PROC_LIST_CONTROL_ASI_CONTABLE` SHALL devolver `COD_ASIENTO`, `COMPORTAMIENTO` (de
`TIPOS_CUENTAS.COMPORTAMIENTO` de la cuenta) y, en las filas con centro de costo, `CAT_CENTRO_COSTO`,
`AGRUPACION_CAT_CENTRO_COSTO`, `AREA_CENTRO_COSTO` y `COND_IMPOSITIVA_CC`, tomados de
`VW_CENTROS_COSTOS`. Los parámetros de entrada y las salidas que ya existían MUST conservar su nombre
y tipo.

#### Scenario: Fila imputada a un centro de costo

- **WHEN** una fila tiene `COD_CENTRO_COSTO` informado
- **THEN** `CAT_CENTRO_COSTO`, `AGRUPACION_CAT_CENTRO_COSTO`, `AREA_CENTRO_COSTO` y
  `COND_IMPOSITIVA_CC` coinciden con la fila de `VW_CENTROS_COSTOS` de ese `COD_CENTRO_COSTO`

#### Scenario: Compatibilidad de la firma

- **WHEN** se compara `RDB$PROCEDURE_PARAMETERS` antes y después del cambio
- **THEN** los 10 parámetros de entrada y las 19 salidas originales conservan nombre y tipo, y se
  agregan `COD_ASIENTO`, `CAT_CENTRO_COSTO`, `AGRUPACION_CAT_CENTRO_COSTO`, `AREA_CENTRO_COSTO`,
  `COND_IMPOSITIVA_CC`, `COMPORTAMIENTO` y `NRO_DOCUMENTO_SOPORTE`
