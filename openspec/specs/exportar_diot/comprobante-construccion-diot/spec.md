# exportar_diot/comprobante-construccion-diot Specification

## Purpose

Informa en la DIOT las facturas de construcción, cargadas con un tipo de comprobante con
`ES_CONSTRUCCION_DIOT` = 1: el neto gravado suma en la columna 12 con el resto de las compras al 16% del
proveedor, y su IVA va aparte a la 38, fuera de las columnas de IVA acreditable.

## Requirements

### Requirement: Marca de construcción en el borrador
`PROC_EXPORTAR_DIOT_BORRADOR` SHALL devolver como última columna de salida `ES_CONSTRUCCION_DIOT SMALLINT`,
con `TIPOS_COMPROBANTES.ES_CONSTRUCCION_DIOT` del tipo del comprobante (0 si es nulo), en los renglones de
contado y de cuotas. En los renglones de comisión bancaria vale 0. Las 38 columnas anteriores conservan
nombre, orden y tipo.

#### Scenario: Renglón de factura de construcción
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` en tepic-prod, después de pasar 0-0000-00002488 al tipo nuevo y corregirlo
- **THEN** su renglón de CPRO-0004 tiene `ES_CONSTRUCCION_DIOT` = 1, `IMPORTE_BASE` = 203315.24 e `IMPORTE_IVA` = 32530.44

#### Scenario: Renglón de otro tipo
- **WHEN** el borrador devuelve un renglón de un comprobante "Factura Compras" (10432) o un renglón de comisión bancaria
- **THEN** `ES_CONSTRUCCION_DIOT` = 0

#### Scenario: Tipo no computable que no es de construcción
- **WHEN** el borrador devuelve un renglón de un comprobante cuyo tipo tiene `IVA_NO_COMPUTABLE` = 1 y `ES_CONSTRUCCION_DIOT` nulo o 0
- **THEN** `ES_CONSTRUCCION_DIOT` = 0

#### Scenario: Firma del borrador
- **WHEN** se consulta `RDB$PROCEDURE_PARAMETERS` de `PROC_EXPORTAR_DIOT_BORRADOR`
- **THEN** hay 2 entradas y 39 salidas: las 38 anteriores sin cambios, seguidas por `ES_CONSTRUCCION_DIOT` (`SMALLINT`)

### Requirement: Cuentas de traslado también en comprobantes no computables
`PROC_EXPORTAR_DIOT_BORRADOR` SHALL ejecutar `PRV_ACT_CTAS_PROV_ALI` sobre todo comprobante que tenga
filas de `DET_COMPROBANTES_PROV_ALICUOTAS` con `ES_IVA` = 1 y `COD_CUENTA_TRASLADO_IVA_1` nulo, sin importar
`IVA_NO_COMPUTABLE` del tipo. El traslado de IVA es el otro lugar que completa esas cuentas, y el borrador
puede ejecutarse antes de generarlo.

#### Scenario: Borrador sobre un comprobante de construcción
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` en tepic-prod con los 6 comprobantes de prueba corregidos
- **THEN** sus filas de alícuota 77 quedan con `COD_CUENTA_TRASLADO_IVA_1` completo, igual que las de cualquier otro comprobante

### Requirement: Columnas 16 y 38 de la DIOT
Por proveedor, `PROC_EXPORTAR_DIOT` SHALL sumar la `IMPORTE_BASE` de los renglones del borrador con
`ES_CONSTRUCCION_DIOT` = 1 e `IMPORTE_IVA` <> 0 en `VALOR_TOTAL_ACTOS_16`, junto con la de los demás
renglones con IVA, truncando el total a entero. `P_COL_16` SHALL valer 0. La suma de su `IMPORTE_IVA`
va a `P_COL_38`, redondeada a 2 decimales, sin `P_FACTOR` y fuera de `IVA_ACREDITABLE_16`, `P_COL_23` y
`P_COL_36`.

#### Scenario: Proveedor con facturas de construcción en octubre
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` en tepic-prod con los 6 comprobantes de prueba corregidos del proveedor 10352 (RFC MLC890417H47)
- **THEN** su renglón tiene `VALOR_TOTAL_ACTOS_16` = 1928264 (377131.73 de otras compras + 1551132.78 de construcción, truncado), `P_COL_16` = 0 y `P_COL_38` = 248181.26, para cualquier factor

#### Scenario: Proveedor solo con construcción
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` en tepic-prod para el proveedor 10436 (RFC SIO020814TB0), que solo tiene renglones con IVA de construcción
- **THEN** su renglón tiene `VALOR_TOTAL_ACTOS_16` = 3644, `P_COL_16` = 0, `P_COL_38` = 583.09 e `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36` en 0

#### Scenario: Construcción fuera de las columnas del 16%
- **WHEN** se compara `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` del proveedor 10352 antes y después del change apt-diot-construccion-neto-columna-12
- **THEN** `IVA_ACREDITABLE_16`, `P_COL_23`, `P_COL_36` y `P_COL_50` no cambian, y solo cambian `VALOR_TOTAL_ACTOS_16` (sube en la base de construcción) y `P_COL_16` (pasa a 0)

#### Scenario: Proveedor sin comprobantes marcados
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` para un proveedor sin comprobantes de tipos con `ES_CONSTRUCCION_DIOT` = 1
- **THEN** `P_COL_16` = 0, `P_COL_38` = 0 y las demás columnas dan lo mismo que antes del change

#### Scenario: Tipo de la columna 38
- **WHEN** se consulta `RDB$PROCEDURE_PARAMETERS` de `PROC_EXPORTAR_DIOT`
- **THEN** `P_COL_38` es `NUMERIC(18,2)`, y las 3 entradas y las demás 53 salidas conservan nombre, orden y tipo

### Requirement: Renglones sin IVA de comprobantes de construcción
`PROC_EXPORTAR_DIOT` SHALL tratar los renglones con `IMPORTE_IVA` = 0 de comprobantes con
`ES_CONSTRUCCION_DIOT` = 1 igual que los de cualquier otro comprobante: van a la columna 51 si son de tasa
0% (alícuota 102), a la 52 si el proveedor es no objeto de IVA, y a la 50 en el resto de los casos.

#### Scenario: Artículo de tasa 0% en una factura de construcción
- **WHEN** una factura del tipo nuevo, pagada en el período, tiene un renglón de CPRO-0003 con la alícuota 102
- **THEN** su `IMPORTE_BASE` suma en `P_COL_51` del proveedor, y no en `P_COL_16`

#### Scenario: Artículo exento en una factura de construcción
- **WHEN** una factura del tipo nuevo, pagada en el período, tiene un renglón sin IVA, con `EXENTO` > 0 y sin la alícuota 102, de un proveedor que liquida IVA
- **THEN** su `IMPORTE_BASE` suma en `P_COL_50`
