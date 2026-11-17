# exportar_diot/tasa-cero-no-objeto-diot Specification

## Purpose

Separa en la DIOT los actos sin IVA en tasa 0% (columna 51), exento (columna 50) y no objeto de IVA
(columna 52). La columna 52 depende de la categoría de IVA del proveedor (no objeto = `COD_CAT_IVA`
2); en los proveedores que liquidan IVA, la 51 y la 50 dependen de la alícuota de cada renglón.

## Requirements

### Requirement: Tasa 0% en el borrador
`PROC_EXPORTAR_DIOT_BORRADOR` SHALL devolver la columna `IMPORTE_TASA_0 NUMERIC(18,3)`, ubicada después
de `COD_PROVEEDOR`. Su valor es el `NETO` del renglón cuando el renglón tiene en
`DET_COMPROBANTES_PROV_ALICUOTAS` una fila de la alícuota 102 con `ES_IVA` = 1, y 0 en los demás
casos. En los renglones de cuotas de facturas a crédito se multiplica por el mismo coeficiente de pago
que `IMPORTE_BASE`.

#### Scenario: Renglón con alícuota 102
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` en tepic-prod, después de la corrección de datos
- **THEN** el renglón de 0-0000-05816242 tiene `IMPORTE_BASE` = 738, `IMPORTE_IVA` = 0 e `IMPORTE_TASA_0` = 738

#### Scenario: Renglón exento sin alícuota
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(11, 2026)` en tepic-prod, después de la corrección de datos
- **THEN** el renglón de CAFE-0910 de 0-0000-00009456 tiene `IMPORTE_BASE` = 370 e `IMPORTE_TASA_0` = 0, y el de CAFE-0909 tiene `IMPORTE_BASE` = 8550 e `IMPORTE_TASA_0` = 8550

#### Scenario: Renglón de comisión bancaria
- **WHEN** el borrador devuelve un renglón de comisión bancaria (sin `COD_COMPROBANTE_PROVEEDOR`)
- **THEN** `IMPORTE_TASA_0` = 0 e `IMPORTE_NO_GRAVADO` = 0

### Requirement: No gravado en el borrador
`PROC_EXPORTAR_DIOT_BORRADOR` SHALL devolver la columna `IMPORTE_NO_GRAVADO NUMERIC(18,3)` después de
`IMPORTE_TASA_0`, con `DET_COMPROBANTES_PROVEEDORES.NO_GRAVADO` del renglón. Es informativa: la DIOT
no la usa. En los renglones de cuotas se multiplica por el coeficiente de pago. `IMPORTE_BASE` sigue
siendo `NETO + NO_GRAVADO + EXENTO`, y las 34 columnas anteriores conservan nombre, orden y tipo.

#### Scenario: Donativo no objeto
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` en tepic-prod
- **THEN** el renglón de A-0000-00000480 tiene `IMPORTE_BASE` = 25000, `IMPORTE_IVA` = 0 e `IMPORTE_NO_GRAVADO` = 25000

### Requirement: Categoría de IVA en el borrador
`PROC_EXPORTAR_DIOT_BORRADOR` SHALL devolver, después de `IMPORTE_NO_GRAVADO`, la columna
`COD_CAT_IVA INTEGER` con `PROVEEDORES.COD_CAT_IVA` del proveedor del renglón, y como última columna
de salida `CAT_IVA VARCHAR(25)` con el texto `CAT_IVA.CAT_IVA` de esa categoría, para que quien
controla el borrador vea la categoría del proveedor. En los renglones de comisión bancaria, las dos
son las del proveedor del banco.

#### Scenario: Categoría del proveedor no objeto
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` en tepic-prod
- **THEN** el renglón de A-0000-00000480 (FAN900512SD5) tiene `COD_CAT_IVA` = 2 y `CAT_IVA` = 'NO OBJETO DE IVA', y los renglones de 0-0000-05816242 tienen `COD_CAT_IVA` = 1 y `CAT_IVA` = 'LIQUIDA IVA'

#### Scenario: Categoría en comisiones
- **WHEN** el borrador devuelve un renglón de comisión bancaria
- **THEN** `COD_CAT_IVA` y `CAT_IVA` son las del proveedor del banco (no nulas)

#### Scenario: Firma del borrador
- **WHEN** se consulta `RDB$PROCEDURE_PARAMETERS` de `PROC_EXPORTAR_DIOT_BORRADOR`
- **THEN** hay 38 salidas: las 34 anteriores sin cambios, seguidas por `IMPORTE_TASA_0` e `IMPORTE_NO_GRAVADO` (`NUMERIC(18,3)`), `COD_CAT_IVA` (`INTEGER`) y `CAT_IVA` (`VARCHAR(25)`)

### Requirement: Columnas 50, 51 y 52 de la DIOT
Por proveedor, `PROC_EXPORTAR_DIOT` SHALL calcular sobre los renglones del borrador con `IMPORTE_IVA` =
0: B = suma de `IMPORTE_BASE` y T = suma de `IMPORTE_TASA_0`. Si el proveedor tiene `COD_CAT_IVA` = 2
(no objeto de IVA), `NO_OBJETO_IVA_NACIONAL` = B, `P_COL_51` = 0 y `P_COL_50` = 0. Si no (liquida
IVA), `P_COL_51` = T, `P_COL_50` = B - T y `NO_OBJETO_IVA_NACIONAL` = 0. Todas truncadas a entero como
la columna 50 actual. Los renglones con IVA no suman en ninguna de las tres, cualquiera sea la
categoría.

#### Scenario: Proveedor con tasa 0%
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, 1)` en tepic-prod, después de la corrección de datos
- **THEN** en el renglón de RFC 'ENA831219N64', `P_COL_51` = 3485 (incluye los 738 de 0-0000-05816242), `NO_OBJETO_IVA_NACIONAL` = 0, y `P_COL_50` + `P_COL_51` es igual al `P_COL_50` de la línea base, 12810 (salvo diferencia de truncado de ±1)

#### Scenario: Proveedor no objeto
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, 1)` en tepic-prod
- **THEN** el renglón de RFC 'FAN900512SD5' tiene `NO_OBJETO_IVA_NACIONAL` = 25000, `P_COL_50` = 0 y `P_COL_51` = 0, y el de 'PHA550227NT9' tiene `NO_OBJETO_IVA_NACIONAL` = 1600, `P_COL_50` = 0 y `P_COL_51` = 0

#### Scenario: Proveedor que liquida IVA con no gravado
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, 1)` en tepic-prod
- **THEN** el renglón de RFC 'CCO8605231N4' tiene `NO_OBJETO_IVA_NACIONAL` = 0 y `P_COL_50` = 1287, igual que en la línea base

#### Scenario: Columna 52 solo para no objeto
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, 1)` y `(11, 2026, 1)` en tepic-prod
- **THEN** los únicos renglones con `NO_OBJETO_IVA_NACIONAL` distinto de 0 son los de proveedores con `COD_CAT_IVA` = 2 ('FAN900512SD5', 'PHA550227NT9' y 'SAD091223KK7' en octubre, 'FAN900512SD5' en noviembre)

#### Scenario: Comprobante mixto tasa 0% y exento
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(11, 2026, 1)` en tepic-prod, después de la corrección de datos
- **THEN** en el renglón de RFC 'VABV720402QI5', los 8550 de CAFE-0909 de 0-0000-00009456 suman en `P_COL_51` y los 370 de CAFE-0910 suman en `P_COL_50`

#### Scenario: Renglón con IVA y no gravado
- **WHEN** un renglón del borrador tiene `IMPORTE_IVA` distinto de 0 e `IMPORTE_NO_GRAVADO` mayor a 0
- **THEN** su `IMPORTE_BASE` completo sigue sumando en `VALOR_TOTAL_ACTOS_16` y no suma en `NO_OBJETO_IVA_NACIONAL`

#### Scenario: Firma de la DIOT sin cambios
- **WHEN** se consulta `RDB$PROCEDURE_PARAMETERS` de `PROC_EXPORTAR_DIOT`
- **THEN** sigue con 3 entradas y 54 salidas, con los mismos nombres y tipos

### Requirement: Corrección de comprobantes cargados antes de la alícuota 102
El script de corrección SHALL tomar los renglones de comprobantes de proveedor no anulados con fecha
entre el 2026-10-01 y el 2026-11-30, de artículos con `COD_ALICUOTA_COMPRA` = 102, con `EXENTO` > 0,
`NETO` = 0, `IVA` = 0 y sin fila de alícuota. En cada uno pasa `EXENTO` a `NETO` (renglón y
cabecera) y agrega la fila de la alícuota 102 con `IMPORTE` 0. No toca ningún otro renglón.

#### Scenario: Corrección de un renglón
- **WHEN** se corre el script en tepic-prod
- **THEN** el renglón de 0-0000-00009399 queda con `NETO` = 8550, `EXENTO` = 0, `IVA` = 0, y con una fila en `DET_COMPROBANTES_PROV_ALICUOTAS` con `COD_ALICUOTA` = 102, `ES_IVA` = 1, `IMPORTE` = 0 y `ORDEN_DETALLE` = 1

#### Scenario: Cabecera consistente
- **WHEN** se corre el script en tepic-prod
- **THEN** en cada comprobante tocado, `COMPROBANTES_PROVEEDORES.NETO` y `EXENTO` siguen siendo iguales a la suma de `NETO` y `EXENTO` de sus renglones, y `TOTAL` no cambia

#### Scenario: Reejecución
- **WHEN** se corre el script por segunda vez
- **THEN** no modifica ningún renglón, porque los ya corregidos tienen `NETO` > 0 y fila de alícuota

#### Scenario: Reversión
- **WHEN** se corre el script de reversión
- **THEN** los renglones con la fila de alícuota que agregó la corrección vuelven a tener el importe en `EXENTO` y `NETO` = 0, la cabecera vuelve a sus valores y esas filas de alícuota se borran
