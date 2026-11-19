# Spec Delta

## ADDED Requirements

### Requirement: Artículos exentos o no gravados del proveedor pasan a tasa 0%
`TMP_CORREGIR_TASA0_PROVEEDOR(P_COD_PROVEEDOR, P_FECHA_DESDE)` SHALL tomar los artículos de los renglones con `EXENTO` o `NO_GRAVADO` > 0, `NETO` = 0 e `IVA` = 0 de los comprobantes no anulados del proveedor desde `P_FECHA_DESDE`. Los que tengan `ARTICULOS.CONDICION_IMPUESTO_VENTA` 'Exento' o 'No gravado' pasan a 'Gravado' y quedan con una sola fila en `ARTICULOS_TIPOS_ALICUOTAS`: la de CAFE-0909 para la alícuota de compra 102.

#### Scenario: Artículo exento del proveedor 10258
- **WHEN** se ejecuta `TMP_CORREGIR_TASA0_PROVEEDOR(10258, '2026-10-01')` en tepic-prod
- **THEN** ARTV-0049 queda con `CONDICION_IMPUESTO_VENTA` = 'Gravado' y una única fila en `ARTICULOS_TIPOS_ALICUOTAS` con `COD_TIPO_ALICUOTA` = 55, `COD_ALICUOTA_COMPRA` = 102, `COD_ALICUOTA_VENTA` = 102 y `LIQUIDA_AUTOMATICAMENTE` = 1

#### Scenario: Artículo no gravado
- **WHEN** se ejecuta el SP para el proveedor 10258
- **THEN** CAFE-1030 ('No gravado') queda igual que ARTV-0049

#### Scenario: Artículo gravado al 16% no se toca
- **WHEN** un renglón del proveedor tiene `EXENTO` > 0 y su artículo es 'Gravado' con alícuota de compra 77
- **THEN** el SP no modifica el artículo ni el renglón, y lo informa en `RENGLONES_EXCLUIDOS`

### Requirement: Renglones del proveedor pasan de exento o no gravado a neto con IVA 0%
`TMP_CORREGIR_TASA0_PROVEEDOR` SHALL tomar los renglones de comprobantes no anulados del proveedor desde `P_FECHA_DESDE` que cumplan: `EXENTO` o `NO_GRAVADO` > 0, `NETO` = 0, `IVA` = 0, sin fila de alícuota y artículo con alícuota de compra 102. En cada uno pasa `EXENTO + NO_GRAVADO` a `NETO`, en el renglón y en la cabecera. Además agrega la fila de la alícuota 102 con `IMPORTE` 0 y `DETALLE` 'IVA 0% AJUSTE T6818 PROV'.

#### Scenario: Renglón exento
- **WHEN** se ejecuta el SP para el proveedor 10258
- **THEN** cada renglón de ARTV-0049 de octubre en adelante queda con `NETO` = su `EXENTO` anterior, `EXENTO` = 0 y una fila en `DET_COMPROBANTES_PROV_ALICUOTAS` con `COD_ALICUOTA` = 102, `COD_TIPO_ALICUOTA` = 55, `ES_IVA` = 1, `ES_PERCEPCION` = 0, `IMPORTE` = 0 y `ORDEN_DETALLE` = `ORDEN` del renglón

#### Scenario: Renglón no gravado
- **WHEN** se ejecuta el SP para el proveedor 10258
- **THEN** los 3 renglones de CAFE-1030 quedan con `NETO` = su `NO_GRAVADO` anterior y `NO_GRAVADO` = 0, con la fila de la alícuota 102

#### Scenario: Cabecera consistente
- **WHEN** termina el SP
- **THEN** en cada comprobante tocado, `COMPROBANTES_PROVEEDORES.NETO`, `EXENTO` y `NO_GRAVADO` son iguales a la suma de los de sus renglones, y `TOTAL` no cambia

#### Scenario: Fuera de rango o anulado
- **WHEN** un comprobante del proveedor tiene fecha anterior a `P_FECHA_DESDE` o `ANULADO` = 1
- **THEN** sus renglones no se modifican

#### Scenario: Reejecución
- **WHEN** se ejecuta el SP dos veces con los mismos parámetros
- **THEN** la segunda devuelve 0 renglones y 0 artículos corregidos

### Requirement: Proveedor con el tipo de alícuota IVA 0%
`TMP_CORREGIR_TASA0_PROVEEDOR` SHALL agregar a `PROVEEDORES_TIPOS_ALICUOTAS` la fila del tipo de alícuota 55 (IVA 0%) para `P_COD_PROVEEDOR` si no la tiene, con el mismo `LIQUIDA` que la del proveedor 10258. Si ya la tiene, no la modifica.

#### Scenario: Proveedor sin IVA 0%
- **WHEN** se ejecuta el SP para un proveedor que solo tiene el tipo 1 (IVA 16%)
- **THEN** queda además con la fila `COD_TIPO_ALICUOTA` = 55 y `LIQUIDA` igual al del proveedor 10258

#### Scenario: Proveedor 10258
- **WHEN** se ejecuta el SP para el proveedor 10258
- **THEN** sus filas de `PROVEEDORES_TIPOS_ALICUOTAS` no cambian

### Requirement: Resultado y validación de la corrección por proveedor
`TMP_CORREGIR_TASA0_PROVEEDOR` SHALL devolver una fila con `RESULTADO` (1 éxito, 0 error), `MENSAJE_ERROR`, `ARTICULOS`, `RENGLONES`, `COMPROBANTES`, `IMPORTE`, `RENGLONES_EXCLUIDOS` y `PROVEEDOR_ASOCIADO` (1 si agregó el tipo 55). Si el proveedor no existe, o si no existe el artículo modelo CAFE-0909 con alícuota 102 o la fila del tipo 55 del proveedor 10258, SHALL devolver `RESULTADO` = 0 sin modificar nada. Ante cualquier error SHALL deshacer todo lo hecho en esa llamada.

#### Scenario: Proveedor inexistente
- **WHEN** se ejecuta el SP con un `P_COD_PROVEEDOR` que no está en `PROVEEDORES`
- **THEN** devuelve `RESULTADO` = 0 con un `MENSAJE_ERROR` que lo indica, y no modifica ninguna tabla

#### Scenario: Ejecución correcta
- **WHEN** se ejecuta el SP para el proveedor 10258 desde el 2026-10-01
- **THEN** devuelve `RESULTADO` = 1 y `RENGLONES` igual al conteo previo del script (185 al 2026-11-16)

### Requirement: Reversión de la corrección por proveedor
Antes de ejecutar el SP para un proveedor, SHALL guardarse un respaldo con el estado previo de los renglones, cabeceras, artículos y configuración del proveedor que el SP va a tocar. El respaldo SHALL alcanzar para dejarlos como estaban, junto con el borrado de las filas de alícuota con `DETALLE` 'IVA 0% AJUSTE T6818 PROV' de ese proveedor.

#### Scenario: Revertir el proveedor 10258
- **WHEN** se corre el respaldo generado antes de la corrección del proveedor 10258
- **THEN** sus renglones, cabeceras, artículos, filas de `ARTICULOS_TIPOS_ALICUOTAS` y `PROVEEDORES_TIPOS_ALICUOTAS` vuelven a los valores previos, y no quedan filas 'IVA 0% AJUSTE T6818 PROV' de sus comprobantes

### Requirement: TIPO_IVA de control en los renglones sin IVA del borrador
`PROC_EXPORTAR_DIOT_BORRADOR` SHALL devolver en `TIPO_IVA`, para cada renglón con `IMPORTE_IVA` = 0, 'IVA TASA 0%' si el renglón del comprobante tiene una fila en `DET_COMPROBANTES_PROV_ALICUOTAS` con la alícuota 102 y `ES_IVA` = 1, o 'EXENTO' si no la tiene y su `EXENTO` es > 0. En los demás renglones, `TIPO_IVA` SHALL seguir como antes. El criterio SHALL tomarse del comprobante y no de la configuración actual del artículo.

#### Scenario: Renglón a tasa 0%
- **WHEN** se genera el borrador de octubre de 2026 y un renglón del proveedor 10258 tiene la fila de la alícuota 102
- **THEN** sale con `TIPO_IVA` = 'IVA TASA 0%' e `IMPORTE_TASA_0` igual a su base

#### Scenario: Renglón exento
- **WHEN** un renglón sin IVA tiene `EXENTO` > 0 y no tiene la alícuota 102
- **THEN** sale con `TIPO_IVA` = 'EXENTO', aunque su artículo hoy esté configurado como tasa 0%

#### Scenario: Renglón con IVA
- **WHEN** un renglón tiene `IMPORTE_IVA` distinto de 0
- **THEN** su `TIPO_IVA` es el mismo que antes del cambio (cuenta de traslado de IVA)

### Requirement: Corrección por lote de artículos
`TMP_CORREGIR_IVA_LOTE_ART(P_COD_FILTRO, P_FECHA_DESDE, P_TIPO)` SHALL dejar los artículos del lote de `TABLA_TEMPORAL_FILTRO_ART` y sus renglones sin IVA como tasa 0% (`P_TIPO` = 'TASA 0%') o como exentos (`P_TIPO` = 'EXENTO'), en los comprobantes no anulados cuya fecha, o la de alguno de sus pagos, sea >= `P_FECHA_DESDE`. Los renglones con IVA no SHALL modificarse.

#### Scenario: Lote a tasa 0%
- **WHEN** se ejecuta el SP con un lote, una fecha y 'TASA 0%'
- **THEN** los renglones sin IVA de esos artículos con `EXENTO` o `NO_GRAVADO` > 0, `NETO` = 0 y sin fila de alícuota pasan a `NETO`, con la fila 102 'IVA 0% AJUSTE T6818 LOTE', y sus proveedores quedan con el tipo de alícuota 55

#### Scenario: Lote exento
- **WHEN** se ejecuta el SP con 'EXENTO'
- **THEN** los renglones sin IVA de esos artículos con `NETO` > 0 y sin otra alícuota de IVA pasan el `NETO` a `EXENTO`, pierden la fila 102 y los artículos quedan 'Exento' sin filas en `ARTICULOS_TIPOS_ALICUOTAS`

#### Scenario: Renglón con IVA
- **WHEN** un renglón de un artículo del lote tiene `IVA` distinto de 0
- **THEN** no se modifica y se cuenta en `RENGLONES_CON_IVA`

#### Scenario: Factura pagada después de la fecha desde
- **WHEN** una factura de fecha anterior a `P_FECHA_DESDE` tiene un pago con fecha >= `P_FECHA_DESDE`
- **THEN** sus renglones se corrigen

#### Scenario: Parámetros inválidos
- **WHEN** `P_TIPO` no es 'TASA 0%' ni 'EXENTO', el lote está vacío o tiene artículos inexistentes
- **THEN** devuelve `RESULTADO` = 0 con `MENSAJE_ERROR` y no modifica nada
