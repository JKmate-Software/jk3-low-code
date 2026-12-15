# exportar_diot/articulos-omitidos-diot Specification

## Purpose

Define qué artículos se excluyen de la DIOT (`PROC_EXPORTAR_DIOT`) mediante el flag
`ARTICULOS.OMITIR_EN_DIOT`, sin sacarlos del borrador (`PROC_EXPORTAR_DIOT_BORRADOR`), que los sigue
mostrando para control. Caso de origen: los renglones de IEPS (`COMB-0003`, `IMP-0009`) de tepic-prod.

## Requirements

### Requirement: Marca de artículo omitido en la DIOT
`ARTICULOS` SHALL tener la columna `OMITIR_EN_DIOT` del dominio `T_BOOLEAN_NULL` (NULL, 0 o 1, sin
default). Con 1, los renglones de ese artículo no se informan en la DIOT; con NULL o 0, se informan
igual que antes de este cambio. En tepic-prod, `COMB-0003` e `IMP-0009` tienen `OMITIR_EN_DIOT` = 1 y
el resto de los artículos queda en NULL.

#### Scenario: Artículos de IEPS marcados
- **WHEN** se consulta `SELECT COD_ARTICULO FROM ARTICULOS WHERE OMITIR_EN_DIOT = 1` en tepic-prod
- **THEN** devuelve exactamente `COMB-0003` e `IMP-0009`

#### Scenario: Valor fuera del dominio
- **WHEN** se intenta `UPDATE ARTICULOS SET OMITIR_EN_DIOT = 2 WHERE COD_ARTICULO = 'COMB-0003'`
- **THEN** Firebird lo rechaza por el `CHECK` de `T_BOOLEAN_NULL`

### Requirement: Exclusión de renglones en PROC_EXPORTAR_DIOT
`PROC_EXPORTAR_DIOT` SHALL excluir del agrupamiento por proveedor los renglones de
`PROC_EXPORTAR_DIOT_BORRADOR` cuyo `ARTICULO` tenga `ARTICULOS.OMITIR_EN_DIOT` = 1, antes de calcular
cualquier columna. Los renglones con `ARTICULO` NULL (comisiones bancarias) y los de artículos con
`OMITIR_EN_DIOT` NULL o 0 se procesan como antes. Si a un proveedor le quedan todos los renglones
excluidos, no sale en la DIOT.

#### Scenario: Proveedor con renglones IEPS y gravados
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, 1)` en tepic-prod
- **THEN** el renglón de `GOC9303301F4` tiene `VALOR_TOTAL_ACTOS_16` = 88325, igual que antes del cambio, y `P_COL_50` = 0 (antes, 2518: la base de `COMB-0003`/`IMP-0009` de ese proveedor era 2518,63)

#### Scenario: Proveedores sin renglones omitidos
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(10, 2026, 1)` en tepic-prod antes y después del cambio
- **THEN** todos los proveedores que no tienen renglones de `COMB-0003` ni `IMP-0009` en el borrador de octubre de 2026 devuelven las 54 columnas con los mismos valores

#### Scenario: Comisiones bancarias
- **WHEN** el borrador del período tiene renglones de comisión bancaria (`ARTICULO` NULL)
- **THEN** `PROC_EXPORTAR_DIOT` los sigue sumando al proveedor del banco

### Requirement: Firma de PROC_EXPORTAR_DIOT sin cambios
La firma de `PROC_EXPORTAR_DIOT` SHALL seguir siendo la misma: 3 entradas y 54 salidas, con los mismos
nombres, orden y tipos.

#### Scenario: Firma sin cambios
- **WHEN** se consulta `RDB$PROCEDURE_PARAMETERS` de `PROC_EXPORTAR_DIOT` en tepic-prod
- **THEN** hay 3 entradas (`P_MES`, `P_ANIO`, `P_FACTOR`) y 54 salidas, iguales a las previas al cambio

### Requirement: El borrador sigue mostrando los artículos omitidos
`PROC_EXPORTAR_DIOT_BORRADOR` SHALL seguir devolviendo los renglones de los artículos con
`OMITIR_EN_DIOT` = 1, con `TIPO_IVA` = NULL en todos ellos (rama de contado y rama de cuotas pagadas de
facturas a crédito), sin importar su IVA, su alícuota ni su `EXENTO`. Las demás salidas de esos renglones
SHALL calcularse igual que antes. Los renglones de artículos con `OMITIR_EN_DIOT` NULL o 0 y los de
comisiones bancarias (`ARTICULO` NULL) SHALL mantener su `TIPO_IVA`. La firma (2 entradas, 39 salidas)
SHALL no cambiar.

#### Scenario: Renglones de IEPS en el borrador
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` en tepic-prod después del cambio
- **THEN** devuelve 115 renglones con `ARTICULO` = 'COMB-0003' y 17 con `ARTICULO` = 'IMP-0009', igual que antes, todos con `TIPO_IVA` NULL

#### Scenario: Omitido exento pierde el tipo
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(11, 2026)` en tepic-prod después del cambio
- **THEN** los 2 renglones de `ND-0004` y los 2 de `ND-0005` (antes con `TIPO_IVA` = 'EXENTO') salen con `TIPO_IVA` NULL y con los mismos `IMPORTE_BASE`, `IMPORTE_IVA`, `PORC_IVA`, `IMPORTE_TASA_0` e `IMPORTE_NO_GRAVADO` que antes

#### Scenario: Renglones no omitidos sin cambios
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT_BORRADOR(11, 2026)` en tepic-prod antes y después del cambio
- **THEN** los renglones cuyo artículo no tiene `OMITIR_EN_DIOT` = 1 (incluidas las comisiones con `ARTICULO` NULL) devuelven el mismo `TIPO_IVA` y la misma cantidad de filas

#### Scenario: DIOT sin cambios
- **WHEN** se ejecuta `PROC_EXPORTAR_DIOT(11, 2026, 1)` en tepic-prod antes y después del cambio
- **THEN** devuelve los mismos renglones con las mismas 54 columnas
