## MODIFIED Requirements

### Requirement: TIPO_IVA de control en los renglones sin IVA del borrador
`PROC_EXPORTAR_DIOT_BORRADOR` SHALL devolver en `TIPO_IVA`, para cada renglón con `IMPORTE_IVA` = 0, 'IVA TASA 0%' si el renglón del comprobante tiene una fila en `DET_COMPROBANTES_PROV_ALICUOTAS` con la alícuota 102 y `ES_IVA` = 1, o 'EXENTO' si no la tiene y su `EXENTO` es > 0. En los demás renglones, `TIPO_IVA` SHALL seguir como antes. El criterio SHALL tomarse del comprobante y no de la configuración actual del artículo. Excepción: en los renglones cuyo artículo tiene `ARTICULOS.OMITIR_EN_DIOT` = 1, `TIPO_IVA` SHALL ser NULL (requisito "El borrador sigue mostrando los artículos omitidos" de `exportar_diot/articulos-omitidos-diot`).

#### Scenario: Renglón a tasa 0%
- **WHEN** se genera el borrador de octubre de 2026 y un renglón del proveedor 10258 tiene la fila de la alícuota 102
- **THEN** sale con `TIPO_IVA` = 'IVA TASA 0%' e `IMPORTE_TASA_0` igual a su base

#### Scenario: Renglón exento
- **WHEN** un renglón sin IVA de un artículo no omitido tiene `EXENTO` > 0 y no tiene la alícuota 102
- **THEN** sale con `TIPO_IVA` = 'EXENTO', aunque su artículo hoy esté configurado como tasa 0%

#### Scenario: Renglón con IVA
- **WHEN** un renglón de un artículo no omitido tiene `IMPORTE_IVA` distinto de 0
- **THEN** su `TIPO_IVA` es el mismo que antes del cambio (cuenta de traslado de IVA)

#### Scenario: Renglón de artículo omitido
- **WHEN** un renglón sin IVA con `EXENTO` > 0 es de un artículo con `OMITIR_EN_DIOT` = 1
- **THEN** sale con `TIPO_IVA` NULL
