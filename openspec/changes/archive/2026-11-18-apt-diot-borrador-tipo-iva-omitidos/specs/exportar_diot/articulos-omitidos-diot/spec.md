## MODIFIED Requirements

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
