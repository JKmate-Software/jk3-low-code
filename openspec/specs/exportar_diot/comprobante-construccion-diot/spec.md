# exportar_diot/comprobante-construccion-diot Specification

## Purpose

Informa en la DIOT las facturas de construcción, cargadas con un tipo de comprobante con
`ES_CONSTRUCCION_DIOT` = 1: el neto gravado suma en la columna 12 con el resto de las compras al 16% del
proveedor, y su IVA va aparte a la 38, fuera de las columnas de IVA acreditable.

## Requirements

### Requirement: Marca de construcción en el borrador
`PROC_EXPORTAR_DIOT_BORRADOR` SHALL devolver la columna de salida `ES_CONSTRUCCION_DIOT SMALLINT` (la 39.ª,
seguida por `IVA_NO_COMPUTABLE` según `exportar_diot/iva-no-acreditable-diot`), con
`TIPOS_COMPROBANTES.ES_CONSTRUCCION_DIOT` del tipo del comprobante (0 si es nulo), en los renglones de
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
- **THEN** hay 2 entradas y 40 salidas: las 38 anteriores sin cambios, seguidas por `ES_CONSTRUCCION_DIOT` (`SMALLINT`) y por `IVA_NO_COMPUTABLE` (`SMALLINT`)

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
renglones con IVA, truncando el total a entero. `P_COL_16` SHALL valer 0. `P_COL_38` SHALL ser la suma del
`IMPORTE_IVA` de los renglones con `ES_CONSTRUCCION_DIOT` = 1 e `IVA_NO_COMPUTABLE` = 1, redondeada a 2
decimales, sin `P_FACTOR` y fuera de `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36`. El IVA de los tipos No
Deducibles (`IVA_NO_COMPUTABLE` = 1 y `ES_CONSTRUCCION_DIOT` = 0) va a `P_COL_37` (requirement "IVA No
Deducible en la columna 37" de `exportar_diot/iva-no-acreditable-diot`), no a la 38. Un tipo marcado
`ES_CONSTRUCCION_DIOT` = 1 sin `IVA_NO_COMPUTABLE` = 1 no lleva su IVA a la 38.

#### Scenario: Proveedor con facturas de construcción en octubre
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` en tepic-prod con los 6 comprobantes de prueba corregidos del proveedor 10352 (RFC MLC890417H47)
- **THEN** su renglón tiene `VALOR_TOTAL_ACTOS_16` = 1928264 (377131.73 de otras compras + 1551132.78 de construcción, truncado), `P_COL_16` = 0 y `P_COL_38` = 248181.26, para cualquier factor; el IVA de sus renglones de tipos No Deducibles del período, si tuviera, va a `P_COL_37`

#### Scenario: Proveedor solo con construcción
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` en tepic-prod para el proveedor 10436 (RFC SIO020814TB0), que solo tiene renglones con IVA de construcción
- **THEN** su renglón tiene `VALOR_TOTAL_ACTOS_16` = 3644, `P_COL_16` = 0, `P_COL_38` = 583.09 e `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36` en 0

#### Scenario: Construcción fuera de las columnas del 16%
- **WHEN** se compara `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` del proveedor 10352 antes y después del change apt-diot-construccion-neto-columna-12
- **THEN** `IVA_ACREDITABLE_16`, `P_COL_23`, `P_COL_36` y `P_COL_50` no cambian, y solo cambian `VALOR_TOTAL_ACTOS_16` (sube en la base de construcción) y `P_COL_16` (pasa a 0)

#### Scenario: Proveedor sin comprobantes marcados
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` para un proveedor sin comprobantes de tipos con `IVA_NO_COMPUTABLE` = 1
- **THEN** `P_COL_16` = 0, `P_COL_37` = 0, `P_COL_38` = 0 y las demás columnas dan lo mismo que antes del change

#### Scenario: Tipo de la columna 38
- **WHEN** se consulta `RDB$PROCEDURE_PARAMETERS` de `PROC_EXPORTAR_DIOT`
- **THEN** `P_COL_38` es `NUMERIC(18,2)`, `P_COL_37` es `NUMERIC(18,2)` (antes `INTEGER`), y las 3 entradas y las demás 52 salidas conservan nombre, orden y tipo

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

### Requirement: Facturas de construcción 2026 de la planilla del cliente
En tepic-prod, los 118 comprobantes de proveedores de `workspace/Correcion Construccion.xlsx` (identificados
por número de comprobante y proveedor) SHALL quedar con `COD_TIPO_COMPROBANTE` = 10941 ("Factura
Construccion"). Cada renglón SHALL tener el IVA discriminado según la tasa del concepto en la planilla, con
su fila en `DET_COMPROBANTES_PROV_ALICUOTAS` (`ES_IVA` = 1):

- 16% (alícuota 77, tipo 1): `NETO = ROUND(T / 1.16, 2)`, `IVA = T - NETO`.
- 0% (alícuota 102, tipo 55): `NETO = T`, `IVA = 0`.

`T` es el total del renglón. `EXENTO` y `NO_GRAVADO` quedan en 0. La cabecera SHALL tener NETO e IVA iguales
a la suma del detalle, y `TOTAL` y el asiento no cambian.

#### Scenario: Anticipo de construcción al 16%
- **WHEN** se consulta en tepic-prod 0-0000-00002401 del proveedor 10352 (MEDIA LUNA), `CPRO-0004`, total 242028.13
- **THEN** tiene tipo 10941, NETO 208644.94, IVA 33383.19, EXENTO 0 y una fila de alícuota 77 con `IMPORTE` 33383.19

#### Scenario: Pasto al 0%
- **WHEN** se consulta 0-0000-00000111 del proveedor 11422 (MARISCAL MOYA), `CPRO-0002`, total 97500
- **THEN** tiene tipo 10941, NETO 97500, IVA 0, EXENTO 0 y una fila de alícuota 102 con `IMPORTE` 0

#### Scenario: Tierra negra al 16%
- **WHEN** se consulta 0-0000-00041428 del proveedor 10712 (CLASIFICADORA), `CPRO-0003`, total 46800
- **THEN** tiene tipo 10941, NETO 40344.83 e IVA 6455.17 (la planilla trae 40344.84 / 6455.16: se aplica el redondeo del SP)

#### Scenario: Mismo número de otro proveedor
- **WHEN** existe un comprobante con el mismo número que uno de la planilla pero de otro proveedor (por ejemplo, 0-0000-00000130 del 12249 o 0-0000-00002444 del 10324)
- **THEN** conserva su tipo y su detalle

#### Scenario: Comprobantes ya corregidos
- **WHEN** se corre la corrección sobre los 8 comprobantes que ya tenían tipo 10941 e IVA (0-0000-00002488, 2489, 2491, 2492, 2493, 2495, 2496 y 0-0000-6377DEE2)
- **THEN** su detalle y su cabecera no cambian

#### Scenario: Totales de la corrección
- **WHEN** se ejecuta `TMP_CORREGIR_IVA_CONSTRUCCION('2026-01-01')` después del cambio de configuración y de tipo
- **THEN** devuelve `RESULTADO` 1, `RENGLONES` 110, `COMPROBANTES` 110, `IMPORTE_IVA` 3177592.27 y `RENGLONES_EXCLUIDOS` 0

### Requirement: Configuración de IVA de los conceptos de construcción
En tepic-prod, los artículos de construcción SHALL tener la configuración de IVA de la planilla: `CPRO-0002`
al 0% (alícuota 102, tipo 55), y `CPRO-0001`, `CPRO-0003`, `CPRO-0004`, `CPRO-0009` y `CPRO-0012` al 16%
(alícuota 77, tipo 1). Cada uno queda 'Gravado' y con una única fila en `ARTICULOS_TIPOS_ALICUOTAS`.

#### Scenario: Conceptos corregidos
- **WHEN** se consultan `ARTICULOS` y `ARTICULOS_TIPOS_ALICUOTAS` de `CPRO-0002`, `CPRO-0003` y `CPRO-0004`
- **THEN** los tres están en 'Gravado'; `CPRO-0002` tiene una sola fila (55, 102, 102, 1), y `CPRO-0003` y `CPRO-0004` una sola fila (1, 77, 77, 1)
