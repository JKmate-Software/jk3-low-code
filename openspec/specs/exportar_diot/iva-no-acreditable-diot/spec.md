# exportar_diot/iva-no-acreditable-diot Specification

## Purpose

Informa fuera de las columnas de IVA acreditable de la DIOT el IVA de los comprobantes de proveedores cuyo
tipo tiene IVA no computable: los No Deducibles en la columna 37 y construcción en la 38. El borrador lo
muestra rotulado para que el usuario lo controle.

## Requirements

### Requirement: Marca de IVA no computable en el borrador
`PROC_EXPORTAR_DIOT_BORRADOR` SHALL devolver como última columna de salida `IVA_NO_COMPUTABLE SMALLINT`,
con `TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE` del tipo del comprobante (0 si es nulo), en los renglones de
contado y de cuotas. En los renglones de comisión bancaria vale 0. Las 39 columnas anteriores conservan
nombre, orden y tipo.

#### Scenario: Renglón de un comprobante No Deducible
- **WHEN** `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` en tepic-prod devuelve un renglón de un comprobante de tipo 10731 o 10940
- **THEN** `IVA_NO_COMPUTABLE` = 1 y `ES_CONSTRUCCION_DIOT` = 0

#### Scenario: Renglón de construcción
- **WHEN** el borrador devuelve un renglón de un comprobante de tipo 10941
- **THEN** `IVA_NO_COMPUTABLE` = 1 y `ES_CONSTRUCCION_DIOT` = 1

#### Scenario: Renglón de otro tipo o comisión bancaria
- **WHEN** el borrador devuelve un renglón de un comprobante "Factura Compras" (10432) o un renglón de comisión bancaria
- **THEN** `IVA_NO_COMPUTABLE` = 0

#### Scenario: Firma del borrador
- **WHEN** se consulta `RDB$PROCEDURE_PARAMETERS` de `PROC_EXPORTAR_DIOT_BORRADOR`
- **THEN** hay 2 entradas y 40 salidas: las 39 anteriores sin cambios, seguidas por `IVA_NO_COMPUTABLE` (`SMALLINT`)

### Requirement: Rótulo de IVA no acreditable en el borrador
En los renglones con `IMPORTE_IVA` <> 0 y `IVA_NO_COMPUTABLE` = 1, `PROC_EXPORTAR_DIOT_BORRADOR` SHALL
devolver `TIPO_IVA` = 'IVA NO ACREDITABLE', en lugar del texto de la cuenta de traslado. Si el artículo
tiene `OMITIR_EN_DIOT` = 1, `TIPO_IVA` sigue saliendo vacío. Los renglones sin IVA conservan su rótulo
(tasa 0%, exento o el vigente).

#### Scenario: Renglón con IVA de un No Deducible
- **WHEN** el borrador de octubre 2026 en tepic-prod devuelve un renglón con IVA de un comprobante 10940 que antes salía como 'IVA IDENTIFICADO ACREDITABLE'
- **THEN** `TIPO_IVA` = 'IVA NO ACREDITABLE' e `IMPORTE_IVA` no cambia

#### Scenario: Renglón de tasa 0% de un No Deducible
- **WHEN** el borrador devuelve un renglón sin IVA, con la alícuota 102, de un comprobante 10731
- **THEN** `TIPO_IVA` = 'IVA TASA 0%'

#### Scenario: Renglón con IVA de otro tipo
- **WHEN** el borrador devuelve un renglón con IVA de un comprobante con `IVA_NO_COMPUTABLE` = 0
- **THEN** `TIPO_IVA` sigue siendo el texto de la cuenta de traslado ('IVA IDENTIFICADO ACREDITABLE', 'IVA NO IDENTIFICADO ACREDITABLE' u otro)

### Requirement: IVA No Deducible en la columna 37
Por proveedor, `PROC_EXPORTAR_DIOT` SHALL sumar en `P_COL_37` el `IMPORTE_IVA` de todos los renglones del
borrador con `IVA_NO_COMPUTABLE` = 1 y `ES_CONSTRUCCION_DIOT` = 0, sea IVA identificado o no identificado.
Se redondea a 2 decimales y no se aplica `P_FACTOR`. Ese IVA no suma en `IVA_ACREDITABLE_16`, `P_COL_23`,
`P_COL_36` ni `P_COL_38`. La `IMPORTE_BASE` de esos renglones sigue sumando en `VALOR_TOTAL_ACTOS_16`.

#### Scenario: Proveedor con No Deducibles en octubre
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` en tepic-prod para un proveedor con renglones con IVA de comprobantes 10731 o 10940
- **THEN** `P_COL_37` del proveedor es la suma redondeada del IVA de esos renglones, e `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36` bajan en lo que esos renglones aportaban antes del change, para cualquier factor
- **AND** `P_COL_38` no incluye ese IVA

#### Scenario: IVA de construcción fuera de la 37
- **WHEN** un proveedor tiene renglones con IVA de un comprobante 10941 (`IVA_NO_COMPUTABLE` = 1 y `ES_CONSTRUCCION_DIOT` = 1)
- **THEN** ese IVA va a `P_COL_38` (`exportar_diot/comprobante-construccion-diot`) y no suma en `P_COL_37`

#### Scenario: IVA no identificado de un No Deducible
- **WHEN** un proveedor tiene un renglón de un comprobante 10731 con `TIPO_IVA` 'IVA NO IDENTIFICADO ACREDITABLE' en la cuenta de traslado e IVA 100.00, y `P_FACTOR` = 0.7525
- **THEN** los 100.00 enteros suman en `P_COL_37` y no aportan nada a `P_COL_23` ni a `P_COL_36`

#### Scenario: Total de octubre
- **WHEN** se suman `P_COL_37` y `P_COL_38` de `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` en tepic-prod antes y después del change
- **THEN** después del change la 37 suma 576.18 (el IVA de 10731 y 10940 del período; antes 0), la 38 sigue en 248764.35 (solo construcción), y la suma de `IVA_ACREDITABLE_16` + `P_COL_23` + `P_COL_36` baja 576.18, con una tolerancia de ±0.01 por proveedor afectado por redondeo

#### Scenario: Base en la columna 12
- **WHEN** se compara `VALOR_TOTAL_ACTOS_16` de `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` de cada proveedor antes y después del change
- **THEN** no cambia

#### Scenario: Proveedor sin comprobantes no computables
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` para un proveedor sin renglones de tipos con `IVA_NO_COMPUTABLE` = 1
- **THEN** todas sus columnas dan lo mismo que antes del change, con `P_COL_37` = 0

#### Scenario: Firma con la columna 37 decimal
- **WHEN** se consulta `RDB$PROCEDURE_PARAMETERS` de `PROC_EXPORTAR_DIOT`
- **THEN** hay 3 entradas y 54 salidas con nombre y orden sin cambios; `P_COL_37` es `NUMERIC(18,2)` (antes `INTEGER`), `P_COL_38` sigue `NUMERIC(18,2)` y las demás 52 salidas conservan su tipo
