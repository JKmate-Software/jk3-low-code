# Spec Delta

## MODIFIED Requirements

### Requirement: Bloqueo de renglones con dependencias
El sistema MUST impedir dividir un renglón de `DET_COMPROBANTES_PROVEEDORES` referenciado por `RELACIONES_COSTOS`, `CUENTAS_SECTORES`, `DET_COTIZACIONES_COMPRAS` o `ATRIBUTOS_DET_COTIZ_COMPRAS`, que pasó por el circuito de compras (`COD_CIRCUITO` no nulo), que tiene movimientos de stock (`HIST_MOVIMIENTOS_ARTICULOS` del mismo comprobante y artículo) o que tiene descuentos o recargos. Las condicionales de centro de costo (`DET_COMPRO_PROV_COND_CC`) no bloquean la división: si el comprobante no está contabilizado se borran con el renglón original (FK en cascada) para regenerarse con el asiento de módulo; si está contabilizado se trasladan a los renglones nuevos (ver "Condicionales trasladadas en un comprobante contabilizado").

#### Scenario: Renglón con centros de costo por condición
- **WHEN** el comprobante está contabilizado, el renglón seleccionado tiene filas en `DET_COMPRO_PROV_COND_CC`, no tiene otra dependencia y el usuario presiona `btnDividirRenglon`
- **THEN** se abre `MODAL_DIVIDIR_RENGLON` y la división queda habilitada

#### Scenario: Renglón con centros de costo por condición en un comprobante no contabilizado
- **WHEN** el comprobante tiene `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` nulo, el renglón tiene filas en `DET_COMPRO_PROV_COND_CC` y no tiene otra dependencia
- **THEN** la división queda habilitada y, al confirmarla, el comprobante queda sin las filas de `DET_COMPRO_PROV_COND_CC` del renglón original

#### Scenario: Renglón que pasó por el circuito de compras
- **WHEN** el renglón tiene `COD_CIRCUITO` cargado
- **THEN** se informa que el renglón pasó por el circuito de compras y no puede dividirse

#### Scenario: Renglón con stock ingresado
- **WHEN** existe un registro en `HIST_MOVIMIENTOS_ARTICULOS` con el `COD_COMPROBANTE_PROVEEDOR` y el `COD_ARTICULO` del renglón
- **THEN** se informa que el artículo tiene movimientos de stock y no puede dividirse

#### Scenario: Renglón con sectores, relaciones de costos o cotizaciones
- **WHEN** el renglón está referenciado por `CUENTAS_SECTORES`, `RELACIONES_COSTOS`, `DET_COTIZACIONES_COMPRAS` o `ATRIBUTOS_DET_COTIZ_COMPRAS`
- **THEN** se informa que el renglón tiene dependencias y no puede dividirse, y no se modifica nada

#### Scenario: Renglón sin dependencias
- **WHEN** el renglón no tiene ninguna de las dependencias listadas
- **THEN** la división queda habilitada

### Requirement: Cálculo de neto e impuestos por artículo destino
En un comprobante no contabilizado, para cada renglón destino el sistema SHALL calcular `NETO`, `IVA` e `IMPUESTO` a partir de su total con la alícuota de compra del artículo para el proveedor del comprobante, a la `FECHA` del comprobante. En un contabilizado los importes se prorratean (ver "Importes prorrateados en un comprobante contabilizado"). En ambos casos se muestran en `GRILLA_DIVISION` antes de confirmar y cada renglón SHALL cumplir `NETO + NO_GRAVADO + EXENTO + IVA + IMPUESTO + PERCEPCION_IVA + PERCEPCION_IMPUESTO = TOTAL`.

#### Scenario: Previsualizar el cálculo
- **WHEN** el usuario agregó los artículos con sus totales y presiona `btnCalcularDivision`
- **THEN** cada fila muestra el `NETO`, `IVA` e `IMPUESTO` calculados según el artículo

#### Scenario: Artículos con distinta alícuota
- **WHEN** en un comprobante no contabilizado un renglón de total 1160 se divide en un artículo con IVA 16% (total 580) y otro exento (total 580)
- **THEN** el primero queda con `NETO` 500 e `IVA` 80, el segundo con `EXENTO` 580 e `IVA` 0, y la suma de totales sigue siendo 1160

#### Scenario: Artículo sin alícuota de compra para el proveedor
- **WHEN** en un comprobante no contabilizado un artículo destino no tiene alícuota de compra configurada para el proveedor, no es exento ni no gravado, y el renglón original tiene base gravable
- **THEN** se informa qué artículo no tiene alícuota y no se calcula ni se graba la división

#### Scenario: Comprobante sin fecha de IVA
- **WHEN** el comprobante es una orden o una entrada de compra, sin `FECHA_IVA`
- **THEN** las alícuotas se toman a su `FECHA` y el IVA se calcula igual que en una factura

### Requirement: Reparto proporcional de conceptos no gravados y percepciones
En un comprobante no contabilizado, el `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA` y `PERCEPCION_IMPUESTO` del renglón original SHALL repartirse entre los renglones destino en proporción a su total; el último renglón absorbe la diferencia de redondeo para que cada concepto sume exactamente lo del original. En un contabilizado el reparto alcanza a todos los importes (ver "Importes prorrateados en un comprobante contabilizado").

#### Scenario: Percepción repartida
- **WHEN** el renglón original tiene `PERCEPCION_IVA` 30 y se divide en dos totales iguales
- **THEN** cada renglón nuevo queda con `PERCEPCION_IVA` 15

### Requirement: Comprobante contabilizado
Un comprobante de proveedor SHALL considerarse contabilizado cuando existe al menos una fila en `ASIENTOS_MODULOS` con su `COD_COMPROBANTE_PROVEEDOR` y `COD_ASIENTO_CONTABLE` no nulo. Si no tiene `ASIENTOS_MODULOS`, o todas sus filas tienen `COD_ASIENTO_CONTABLE` nulo, no está contabilizado. Que esté contabilizado no impide dividir un renglón: la división se trata como una reclasificación de artículos que no altera la contabilidad (misma cuenta, misma alícuota, importes prorrateados, mismo centro de costo y condicionales trasladadas).

#### Scenario: Asiento de módulo pasado a la contabilidad
- **WHEN** el comprobante tiene una fila en `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` cargado
- **THEN** se considera contabilizado y la división de sus renglones sigue habilitada

#### Scenario: Asiento de módulo sin contabilizar
- **WHEN** el comprobante tiene `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` nulo
- **THEN** se considera no contabilizado

#### Scenario: Sin asiento de módulo
- **WHEN** el comprobante no tiene ninguna fila en `ASIENTOS_MODULOS`
- **THEN** se considera no contabilizado

## ADDED Requirements

### Requirement: Misma alícuota en un comprobante contabilizado
Si el comprobante está contabilizado y el renglón original tiene base gravable (`TOTAL - NO_GRAVADO - EXENTO - PERCEPCION_IVA - PERCEPCION_IMPUESTO > 0`), cada artículo destino MUST dar, sobre esa base y con su alícuota de compra para el proveedor a la `FECHA` del comprobante, el mismo `IVA` e `IMPUESTO` que el renglón original tiene grabados (diferencia de hasta 0,01) y nada exento ni no gravado. Si no, no se calcula ni se graba la división.

#### Scenario: Destino con otra alícuota
- **WHEN** el comprobante está contabilizado, el renglón original tiene IVA 16% grabado y un artículo destino es exento
- **THEN** `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_DIV_RENGLON_PROV` devuelven `RESULTADO` 0 con "El comprobante está contabilizado y el artículo <destino> no tiene la misma alícuota que el renglón del artículo <original>." y no se graba nada

#### Scenario: Contabilizado sin condicionales con otra alícuota
- **WHEN** el comprobante está contabilizado, el renglón no tiene `DET_COMPRO_PROV_COND_CC` y un destino tiene otra alícuota
- **THEN** la división se rechaza con el mismo mensaje (antes se recalculaba el IVA)

#### Scenario: Renglón sin base gravable
- **WHEN** el comprobante está contabilizado y el renglón original es todo no gravado, exento o percepción
- **THEN** no se compara la alícuota de los destinos

### Requirement: Importes prorrateados en un comprobante contabilizado
Si el comprobante está contabilizado, cada renglón destino *i* SHALL tomar `IVA`, `IMPUESTO`, `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA` y `PERCEPCION_IMPUESTO` del original multiplicados por `TOTALᵢ / TOTAL` y redondeados a 2 decimales; el último destino recibe el resto. `NETO` cierra el renglón contra su total e `IMPORTE = NETO + NO_GRAVADO + EXENTO`. La suma de cada importe de los renglones nuevos MUST ser igual a la del original.

#### Scenario: División en partes iguales
- **WHEN** en un comprobante contabilizado un renglón con `TOTAL` 1160, `NETO` 1000 e `IVA` 160 se divide en dos destinos de total 580 con la misma cuenta y alícuota
- **THEN** cada renglón nuevo queda con `NETO` 500 e `IVA` 80, y `GRILLA_DIVISION` los muestra así al presionar `btnCalcularDivision`

#### Scenario: Redondeo
- **WHEN** en un comprobante contabilizado un renglón con `IVA` 100 se divide en tres destinos de igual total
- **THEN** los dos primeros quedan con `IVA` 33,33, el último con 33,34, y la suma de `NETO` de los nuevos es igual al `NETO` del original

### Requirement: Alícuotas y condicionales trasladadas en un comprobante contabilizado
Al confirmar una división sobre un comprobante contabilizado, cada fila de `DET_COMPRO_PROV_COND_CC` del renglón original SHALL copiarse a cada renglón nuevo con el mismo `COD_CONDICIONAL` y `ORIGEN` y su `IMPORTE_REFERENCIA` multiplicado por `TOTALᵢ / TOTAL` (2 decimales, el último renglón recibe el resto). Cada fila de `DET_COMPROBANTES_PROV_ALICUOTAS` con `ORDEN_DETALLE` igual al renglón original SHALL repartirse en una fila por renglón nuevo, con `ORDEN_DETALLE` = el renglón nuevo, `IMPORTE` multiplicado por `TOTALᵢ / TOTAL` (el último recibe el resto) y la misma alícuota y cuentas de traslado; las `DET_COMPRO_PROV_ALI_COND_CC` de cada fila de alícuota original se copian a sus filas nuevas con el `IMPORTE_REFERENCIA` prorrateado igual. Las condicionales del renglón original, sus filas de alícuotas y las condicionales de esas filas MUST dejar de existir, en la misma transacción. Un comprobante no contabilizado no se ve afectado.

#### Scenario: Condicional por centro de costo
- **WHEN** el renglón original de un contabilizado tiene una fila de `DET_COMPRO_PROV_COND_CC` con `COD_CONDICIONAL` 30, `ORIGEN` 'CENTRO COSTO' e `IMPORTE_REFERENCIA` 1000, y se divide en dos destinos de igual total
- **THEN** cada renglón nuevo tiene una fila con `COD_CONDICIONAL` 30, `ORIGEN` 'CENTRO COSTO' e `IMPORTE_REFERENCIA` 500, y no queda ninguna fila con el `ORDEN` del original

#### Scenario: Alícuotas y sus condicionales
- **WHEN** el renglón original de un contabilizado (`TOTAL` 13050) tiene una fila de `DET_COMPROBANTES_PROV_ALICUOTAS` IVA 16% con `IMPORTE` 1800 y dos filas de `DET_COMPRO_PROV_ALI_COND_CC` de 1800, y se divide en dos destinos de igual total
- **THEN** cada renglón nuevo tiene una fila de alícuota IVA 16% de 900 con su `ORDEN_DETALLE` y dos condicionales de alícuota de 900, y no queda ninguna fila de alícuota con `ORDEN_DETALLE` igual al renglón original

#### Scenario: DIOT por renglón nuevo
- **WHEN** después de dividir un renglón de un contabilizado se exporta la DIOT del período
- **THEN** cada renglón nuevo sale con el tipo de IVA y las retenciones de su fila de alícuota

#### Scenario: Asiento intacto
- **WHEN** se confirma la división de un renglón de un comprobante contabilizado
- **THEN** `ASIENTOS_MODULOS`, `DET_ASIENTOS_MODULOS`, `IMPUTACIONES_DET_MOD` y el asiento contable quedan sin cambios
