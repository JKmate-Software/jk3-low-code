# exportar_diot/iva-renglones-segun-articulo Specification

## Purpose

Corrección descartable en tepic-prod (`TMP_CORREGIR_IVA_FACTURAS_ART`) que alinea el desglose de IVA de los
renglones de facturas de proveedor con la configuración actual de su artículo, para que la DIOT salga bien
después de reclasificar comprobantes o artículos, sin modificar artículos ni asientos.

## Requirements

### Requirement: Alcance de la corrección
`TMP_CORREGIR_IVA_FACTURAS_ART(P_FECHA_DESDE)` SHALL considerar solo renglones de comprobantes de proveedor no anulados, de tipos con `TIPO_COMPROBANTE` 'Factura' y `PASAJE_CONTABLE` = 1, cuya fecha, o la de alguno de sus pagos (contado o cuota), sea >= `P_FECHA_DESDE`. No SHALL modificar `ARTICULOS`, `ARTICULOS_TIPOS_ALICUOTAS` ni los asientos.

#### Scenario: Fecha desde obligatoria
- **WHEN** se ejecuta `TMP_CORREGIR_IVA_FACTURAS_ART(NULL)`
- **THEN** devuelve `RESULTADO` = 0 y `MENSAJE_ERROR` 'P_FECHA_DESDE es obligatorio.' sin modificar nada

#### Scenario: Orden de compra fuera de alcance
- **WHEN** un renglón de un comprobante de tipo que no es 'Factura' no coincide con la configuración de su artículo
- **THEN** el SP no lo modifica ni lo cuenta

### Requirement: Casos A y B solo en tipos con IVA computable
Los casos A (exento o no gravado sin alícuotas → tasa 0% con fila 102) y B (neto con fila 102 de artículo 'Exento' → exento) SHALL aplicarse igual que hasta ahora, pero solo a comprobantes de tipos con `IVA_NO_COMPUTABLE` nulo o 0. Sus renglones con IVA no SHALL modificarse.

#### Scenario: Tasa 0% en una factura común
- **WHEN** un renglón de una factura de tipo 10432 tiene `NETO` = 0, `NO_GRAVADO` > 0, ninguna fila de alícuota y su artículo tiene alícuota de compra 102
- **THEN** pasa `NO_GRAVADO` a `NETO` (renglón y cabecera) y agrega la fila 102 con `IMPORTE` 0 y `DETALLE` 'IVA 0% AJUSTE CONFIG ART'

#### Scenario: Tipo no computable fuera de A y B
- **WHEN** el mismo renglón pertenece a un comprobante de tipo 10940 (`IVA_NO_COMPUTABLE` = 1)
- **THEN** los casos A y B no lo toman; lo resuelve el modo no computable

### Requirement: Configuración destino del artículo en tipos no computables
En comprobantes de tipos con `IVA_NO_COMPUTABLE` = 1, el SP SHALL determinar la configuración destino del artículo del renglón así: 'Gravado' con una única fila en `ARTICULOS_TIPOS_ALICUOTAS` de alícuota de compra 77 → 16%; 'Gravado' con una única fila de alícuota 102 → 0%; 'Exento' sin filas → exento; 'No gravado' sin filas → no gravado. Cualquier otra configuración SHALL contarse como excluida sin modificar el renglón.

#### Scenario: Artículo con dos alícuotas
- **WHEN** el artículo del renglón tiene dos filas en `ARTICULOS_TIPOS_ALICUOTAS`
- **THEN** el renglón no se modifica y suma en `RENGLONES_EXCLUIDOS`

### Requirement: Rearmado del renglón no computable en cualquier dirección
Para cada renglón no alineado con su configuración destino, el SP SHALL tomar `T` = `NETO` + `EXENTO` + `NO_GRAVADO` + `IVA` del renglón, borrar sus filas de alícuota con `ES_IVA` = 1 y dejarlo así: 16% → `NETO` = ROUND(T / 1.16, 2), `IVA` = T − `NETO`, fila 77; 0% → `NETO` = T, fila 102 con `IMPORTE` 0; exento → `EXENTO` = T; no gravado → `NO_GRAVADO` = T. Los demás importes quedan en 0.

#### Scenario: De no gravado a 16%
- **WHEN** un renglón de un comprobante de tipo 10731 tiene `NO_GRAVADO` = 116 y `IVA` = 0, y su artículo es 'Gravado' con alícuota de compra 77 (tipo 1)
- **THEN** queda con `NETO` = 100, `IVA` = 16, `NO_GRAVADO` = 0 y una fila de alícuota 77, tipo 1, `IMPORTE` 16, `ES_IVA` 1 y `DETALLE` 'IVA 16% AJUSTE NO COMPUTABLE'

#### Scenario: De 16% a exento
- **WHEN** un renglón de un comprobante de tipo 10940 tiene `NETO` = 100, `IVA` = 16 y una fila 77, y su artículo es 'Exento' sin alícuotas
- **THEN** queda con `EXENTO` = 116, `NETO` = 0, `IVA` = 0 y sin filas de alícuota con `ES_IVA` = 1

#### Scenario: De 16% a tasa 0%
- **WHEN** un renglón de un comprobante de tipo 10940 tiene `NETO` = 100, `IVA` = 16 y una fila 77, y su artículo es 'Gravado' con alícuota de compra 102 (tipo 55)
- **THEN** queda con `NETO` = 116, `IVA` = 0 y una sola fila de IVA: 102, tipo 55, `IMPORTE` 0, `DETALLE` 'IVA 0% AJUSTE NO COMPUTABLE'

#### Scenario: Renglón ya alineado
- **WHEN** un renglón de 16% tiene `IVA` > 0, `EXENTO` = `NO_GRAVADO` = 0 y una única fila de IVA 77
- **THEN** no se modifica ni se cuenta

### Requirement: Importes, retenciones y cabecera del comprobante no computable
Al rearmar un renglón, el SP SHALL conservar `T`, el `TOTAL` del renglón, el `TOTAL` de la cabecera y las filas de alícuota con `ES_IVA` = 0 (retenciones). La cabecera SHALL quedar con `NETO`, `IVA`, `EXENTO` y `NO_GRAVADO` iguales a la suma de sus renglones.

#### Scenario: Renglón con retención ISR
- **WHEN** se rearma un renglón con `NO_GRAVADO` = 911.39 y una fila 97/46 ISR RESICO de −11.39, y su artículo es 'Gravado' con alícuota 102
- **THEN** queda con `NETO` = 911.39, la fila de ISR sin cambios, una fila 102 nueva y `TOTAL` = 900 en el renglón y en la cabecera

### Requirement: Misma cuenta del asiento
Un comprobante no computable SHALL corregirse solo si tiene exactamente un asiento de módulo (`ASIENTOS_MODULOS.COD_COMPROBANTE_PROVEEDOR`) y si, por cada `ARTICULOS.COD_CUENTA_COMPRA` de los artículos de sus renglones, la suma de `T` coincide (±0.05) con `DEBE` − `HABER` de las líneas de ese asiento en esa cuenta. Si no se cumple, ninguno de sus renglones SHALL modificarse.

#### Scenario: Artículo reclasificado con otra cuenta
- **WHEN** el artículo de un renglón se cambió por otro cuya `COD_CUENTA_COMPRA` no es la cuenta del gasto en el asiento del comprobante
- **THEN** ningún renglón del comprobante se modifica y suman en `RENGLONES_EXCL_CUENTA`

#### Scenario: Comprobante sin asiento
- **WHEN** un comprobante no computable con renglones no alineados no tiene asiento de módulo
- **THEN** no se modifica y sus renglones no alineados suman en `RENGLONES_EXCL_CUENTA`

#### Scenario: Asiento sin cambios
- **WHEN** se corrige un comprobante no computable
- **THEN** sus filas de `ASIENTOS_MODULOS` y `DET_ASIENTOS_MODULOS` no cambian, y regenerar el asiento con `GENERAR_ASIENTO_PROV` daría los mismos importes por cuenta

### Requirement: Proveedor con el tipo de alícuota del artículo
Si un renglón no computable queda en 16% o 0% y el proveedor no tiene ese `COD_TIPO_ALICUOTA` en `PROVEEDORES_TIPOS_ALICUOTAS`, el SP SHALL agregarlo con el `LIQUIDA` que tiene el proveedor 10258 para ese tipo. Si el proveedor 10258 no lo tiene, el renglón SHALL contarse como excluido sin modificarse.

#### Scenario: Proveedor sin el tipo 55
- **WHEN** se rearma a 0% un renglón de un proveedor sin el tipo 55
- **THEN** el proveedor queda con el tipo 55 y el `LIQUIDA` del proveedor 10258, y `PROVEEDORES_ASOCIADOS` suma 1

### Requirement: Resultado de la corrección
El SP SHALL devolver una fila con `RESULTADO`, `MENSAJE_ERROR`, `RENGLONES_TASA0`, `IMPORTE_TASA0`, `RENGLONES_EXENTO`, `IMPORTE_EXENTO` (casos A y B), `RENGLONES_NO_COMPUTABLE`, `IMPORTE_NO_COMPUTABLE`, `COMPROBANTES`, `PROVEEDORES_ASOCIADOS`, `RENGLONES_EXCLUIDOS` y `RENGLONES_EXCL_CUENTA`. Ante un error de la base SHALL propagarlo sin modificar nada.

#### Scenario: Segunda corrida
- **WHEN** se ejecuta dos veces seguidas `TMP_CORREGIR_IVA_FACTURAS_ART('2026-10-01')`
- **THEN** la segunda devuelve `RENGLONES_TASA0`, `RENGLONES_EXENTO` y `RENGLONES_NO_COMPUTABLE` en 0

### Requirement: Conformidad con la planilla de la contadora
Los comprobantes de la planilla `Correcion Articulos No Deducibles.xlsx` SHALL compararse contra tepic-prod por tipo, Tasa 0%, Exento, Gravado, IVA, Otros impuestos, Total factura y artículos (tolerancia ±0.05), y cada uno SHALL quedar clasificado en un informe. Solo las diferencias de desglose que conservan el importe del renglón, el `TOTAL`, el artículo, el tipo y el asiento SHALL corregirse, con respaldo previo y ok puntual; las demás SHALL informarse sin modificar nada.

#### Scenario: Comprobante conforme
- **WHEN** los importes y artículos de un comprobante en tepic-prod coinciden con su fila de la planilla
- **THEN** queda clasificado OK y no se modifica

#### Scenario: Diferencia de desglose
- **WHEN** un comprobante con un único renglón de Gravado tiene en tepic-prod `NETO` 498.41 e `IVA` 79.75 y la planilla indica Gravado 498.42 e IVA 79.74, con el mismo total
- **THEN** la corrección deja el renglón, su fila 77 y la cabecera con 498.42 y 79.74, sin cambiar `TOTAL` ni el asiento

#### Scenario: Cambio de artículo o tipo pendiente
- **WHEN** la planilla indica Tasa 0% en un comprobante que en tepic-prod no tiene renglón con fila 102, o un tipo de comprobante distinto
- **THEN** queda clasificado ARTICULO o TIPO en el informe y no se modifica

#### Scenario: Fila de la planilla que no cierra
- **WHEN** en una fila de la planilla Tasa 0% + Exento + Gravado + IVA + Otros impuestos difiere de Total factura en más de 0.05
- **THEN** el comprobante queda A CONFIRMAR y no se modifica

### Requirement: Reversión de una corrida
El script SHALL permitir armar, antes de cada corrida, un respaldo que deje los renglones, las cabeceras, las filas de alícuota y los proveedores tocados como estaban.

#### Scenario: Revertir una corrida no computable
- **WHEN** se corre el respaldo armado antes de una corrida que rearmó renglones de tipos no computables
- **THEN** esos renglones y sus cabeceras vuelven a sus importes previos, se borran las filas 'IVA 16% AJUSTE NO COMPUTABLE' e 'IVA 0% AJUSTE NO COMPUTABLE', se reinsertan las filas de IVA borradas y se quitan los tipos de alícuota agregados a proveedores
