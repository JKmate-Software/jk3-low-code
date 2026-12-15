# iva-comisiones-bancarias-diot Specification

## Purpose

Define cómo el IVA de las comisiones bancarias, cargadas como movimientos varios de fondos sin
comprobante de proveedor, entra en `PROC_EXPORTAR_DIOT_BORRADOR` y en `PROC_EXPORTAR_DIOT` con el
banco como proveedor.

## Requirements

### Requirement: Identificación de los movimientos de comisiones bancarias
`PROC_EXPORTAR_DIOT_BORRADOR(P_MES, P_ANIO)` SHALL devolver un renglón por cada movimiento de
`MOVIMIENTOS_FONDOS` del período (por `FECHA`) con `COD_TIPO_COMPROBANTE` = 10701, `ANULADO` = 0, un
detalle de la cuenta de fondos 13748 con `DEBE` > 0 y al menos un detalle de la cuenta 14413. Ningún
otro movimiento de fondos sin comprobante de proveedor SHALL entrar.

#### Scenario: Septiembre 2026 en tepic local
- **WHEN** todos los bancos de las contracuentas tienen proveedor y se ejecuta `SELECT * FROM PROC_EXPORTAR_DIOT_BORRADOR(9, 2026)`
- **THEN** los renglones con `COD_COMPROBANTE_PROVEEDOR` nulo son 32 y su `IMPORTE_IVA` suma 12381.01

#### Scenario: Octubre 2026 contra la planilla del contador
- **WHEN** todos los bancos de las contracuentas tienen proveedor y se ejecuta `SELECT * FROM PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` en una base con octubre completo
- **THEN** los renglones con `COD_COMPROBANTE_PROVEEDOR` nulo son los 31 de `workspace/IVA DE COMISIONES BANCARIAS.xlsx` (C-0009-00000596 a C-0009-00000656) y su `IMPORTE_IVA` suma 10538.37

#### Scenario: Movimiento vario a la 305 sin comisión
- **WHEN** un movimiento tipo 10701 tiene la cuenta 13748 al debe pero no tiene la cuenta 14413
- **THEN** no aparece en `PROC_EXPORTAR_DIOT_BORRADOR`

#### Scenario: Movimiento anulado
- **WHEN** un movimiento de comisiones tiene `ANULADO` = 1
- **THEN** no aparece en `PROC_EXPORTAR_DIOT_BORRADOR`

### Requirement: Importes del renglón de comisión
En cada renglón de comisión, `IMPORTE_IVA` SHALL ser la suma del `DEBE` de la cuenta 13748,
`IMPORTE_BASE` la suma del `DEBE` de la cuenta 14413, `TOTAL_FACTURA` = base + IVA, `PORC_IVA` con la
misma fórmula de los otros bloques y `TIPO_IVA` la descripción de la cuenta de fondos 13748. Las
retenciones SHALL valer 0 y sus tipos nulos.

#### Scenario: Movimiento C-0009-00000596
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` con el banco de la cuenta 14516 con proveedor
- **THEN** el renglón con `NRO_COMPROBANTE` = 'C-0009-00000596' tiene `IMPORTE_BASE` = 3737.99, `IMPORTE_IVA` = 598.07, `TOTAL_FACTURA` = 4336.06, `PORC_IVA` = 16 y `TIPO_IVA` = 'IVA NO IDENTIFICADO ACREDITABLE'

### Requirement: Proveedor del renglón de comisión desde el banco de la contracuenta
El proveedor del renglón SHALL salir de la cuenta de fondos del movimiento con `HABER` > 0: su
`COD_BANCO` es el `COD_ENTIDAD` de `ENTIDADES`, cuyo `COD_PROVEEDOR` da `RFC` (`PROVEEDORES.CUIT`),
`RAZON_SOCIAL` y `COD_PROVEEDOR`. Si la cuenta no tiene banco o el banco no tiene proveedor, el
movimiento SHALL quedar afuera.

#### Scenario: Comisión de BBVA
- **WHEN** el banco de la cuenta 13616 (BBVA BANCOMER, entidad 1101231) tiene `ENTIDADES.COD_PROVEEDOR` = X y se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)`
- **THEN** el renglón de C-0009-00000606 tiene `COD_PROVEEDOR` = X y `RFC` y `RAZON_SOCIAL` iguales a `CUIT` y `RAZON_SOCIAL` de X en `PROVEEDORES` (en tepic-prod, X = 13674, 'BBA830831LJ2', 'BBVA MEXICO, S.A.')

#### Scenario: Banco sin proveedor
- **WHEN** `ENTIDADES.COD_PROVEEDOR` del banco de la contracuenta es nulo
- **THEN** el movimiento no aparece en `PROC_EXPORTAR_DIOT_BORRADOR`

#### Scenario: Cuenta de fondos sin banco
- **WHEN** la contracuenta es la 14523 (BANORTE INVERSION) con `COD_BANCO` nulo
- **THEN** el movimiento C-0009-00000656 no aparece en `PROC_EXPORTAR_DIOT_BORRADOR`

### Requirement: Datos de referencia del renglón de comisión
`FECHA` y `FECHA_PAGO` SHALL ser la fecha del movimiento, `TIPO_COMPROBANTE` la descripción del tipo
de comprobante, `NRO_COMPROBANTE` el número del movimiento, `NRO_COMPROBANTE_PAGO` =
`COALESCE(NRO_COMPROBANTE_FONDO, NRO_COMPROBANTE)`, `IMPORTE_PAGADO` el total del movimiento y
`CONCEPTO` su concepto. `COD_COMPROBANTE_PROVEEDOR`, `UUID_XML` y los campos de traslado y XML SHALL
ser nulos.

#### Scenario: Referencias del movimiento
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)`
- **THEN** el renglón de C-0009-00000656 (con banco asignado) tiene `FECHA` = 2026-10-30, `TIPO_COMPROBANTE` = descripción del tipo 10701, `IMPORTE_PAGADO` = 580, `CONCEPTO` = 'COMISIONES BANORTE INVERSION' y `COD_COMPROBANTE_PROVEEDOR` nulo

### Requirement: Columna COD_PROVEEDOR en el borrador
`PROC_EXPORTAR_DIOT_BORRADOR` SHALL agregar al final de sus columnas de salida `COD_PROVEEDOR
INTEGER`: el proveedor del comprobante en los renglones de facturas y el proveedor del banco en los de
comisiones. Las 33 columnas existentes SHALL conservar nombre, orden y tipo.

#### Scenario: Renglón de factura
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(9, 2026)`
- **THEN** en cada renglón con `COD_COMPROBANTE_PROVEEDOR` informado, `COD_PROVEEDOR` es el `COD_PROVEEDOR` de ese comprobante en `COMPROBANTES_PROVEEDORES`

#### Scenario: Firma
- **WHEN** se consulta `RDB$PROCEDURE_PARAMETERS` de `PROC_EXPORTAR_DIOT_BORRADOR`
- **THEN** tiene 34 columnas de salida, la última `COD_PROVEEDOR` INTEGER, y las 33 primeras iguales a las anteriores

### Requirement: Comisiones bancarias en la DIOT final
`PROC_EXPORTAR_DIOT(P_MES, P_ANIO, P_FACTOR)` SHALL agrupar los renglones del borrador por su
`COD_PROVEEDOR`, de modo que el IVA de comisiones se sume al banco como proveedor y se reparta entre
`P_COL_23` y `P_COL_36` según `exportar_diot/desglose-iva-acreditable-diot`. Para los renglones de
facturas el resultado SHALL ser el mismo que antes del cambio.

#### Scenario: Banco en la DIOT
- **WHEN** los bancos tienen proveedor asignado y se ejecuta `PROC_EXPORTAR_DIOT(9, 2026, 1)`
- **THEN** por cada proveedor de banco sale un renglón con su RFC, y `P_COL_23` + `P_COL_36` = ROUND(suma del `IMPORTE_IVA` no identificado de ese proveedor en el borrador, 2), comisiones incluidas

#### Scenario: Facturas sin cambios
- **WHEN** ningún banco tiene proveedor asignado y se ejecuta `PROC_EXPORTAR_DIOT(9, 2026, 0.7525)`
- **THEN** el resultado es idéntico, renglón por renglón, al de antes de aplicar el cambio
