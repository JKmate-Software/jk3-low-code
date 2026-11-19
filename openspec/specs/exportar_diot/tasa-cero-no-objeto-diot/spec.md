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
