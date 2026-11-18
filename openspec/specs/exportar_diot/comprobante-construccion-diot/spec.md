# exportar_diot/comprobante-construccion-diot Specification

## Purpose

Informa en la DIOT las facturas de construcción, cargadas con un tipo de comprobante con
`ES_CONSTRUCCION_DIOT` = 1, en columnas propias: el neto gravado en la 16 y su IVA en la 38, separados
del resto de las compras del mismo proveedor.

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
Por proveedor, `PROC_EXPORTAR_DIOT` SHALL sumar los renglones del borrador con `ES_CONSTRUCCION_DIOT` = 1
e `IMPORTE_IVA` <> 0 aparte: la suma de `IMPORTE_BASE` va a `P_COL_16`, truncada a entero, y la suma de
`IMPORTE_IVA` va a `P_COL_38`, redondeada a 2 decimales. Esos renglones no suman en
`VALOR_TOTAL_ACTOS_16`, `IVA_ACREDITABLE_16`, `P_COL_23` ni `P_COL_36`, y `P_FACTOR` no se les aplica.

#### Scenario: Proveedor con facturas de construcción en octubre
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` en tepic-prod con los 6 comprobantes de prueba corregidos y sin otros comprobantes marcados del proveedor 10352
- **THEN** el renglón del 10352 tiene `P_COL_16` = 1551132 y `P_COL_38` = 248181.26, para cualquier factor

#### Scenario: Construcción fuera de las columnas del 16%
- **WHEN** se compara `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` del proveedor 10352 antes y después de la corrección
- **THEN** `VALOR_TOTAL_ACTOS_16`, `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36` no incluyen los importes de los 6 comprobantes, y `P_COL_50` baja en 1799314 (el total de los 6, que hoy suma como exento)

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
