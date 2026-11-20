# division-renglon-articulo Specification

## Purpose

Permite repartir un renglón de artículo de un comprobante de proveedor ya cargado entre varios artículos, sin anular el comprobante y sin alterar sus totales, cuotas ni asiento contable.

## Requirements

### Requirement: Acción Dividir sobre un renglón de artículo
El formulario `abm/modificarComprobantesProveedores` SHALL ofrecer un botón `btnDividirRenglon` que, con un único renglón seleccionado en `GRIDARTICULOS` que puede dividirse, abre el modal `MODAL_DIVIDIR_RENGLON` con el artículo, detalle y `TOTAL` del original y la grilla `GRILLA_DIVISION`. Al abrir, el staging de ese renglón SHALL quedar vacío.

#### Scenario: Abrir la división con un renglón seleccionado
- **WHEN** el usuario selecciona un renglón sin dependencias de `GRIDARTICULOS` y presiona `btnDividirRenglon`
- **THEN** se abre `MODAL_DIVIDIR_RENGLON` con el `COD_ARTICULO`, `DETALLE` y `TOTAL` del renglón y `GRILLA_DIVISION` vacía

#### Scenario: Reapertura sin haber confirmado
- **WHEN** el usuario cargó destinos, cerró el modal sin confirmar y vuelve a abrir la división del mismo renglón
- **THEN** `GRILLA_DIVISION` aparece vacía

#### Scenario: Renglón con dependencias al abrir
- **WHEN** el usuario presiona `btnDividirRenglon` sobre un renglón con alguna de las dependencias que bloquean la división
- **THEN** se muestra un `BSAlert` con el motivo y no se abre el modal

#### Scenario: Sin renglón seleccionado
- **WHEN** el usuario presiona `btnDividirRenglon` sin un renglón seleccionado en `GRIDARTICULOS`, o sin comprobante cargado
- **THEN** se muestra un `BSAlert` indicando que debe seleccionar un renglón y no se abre el modal

### Requirement: Carga de artículos destino
Los artículos destino SHALL agregarse con `selDivArticulo`, `txtDivTotal` y `btnAgregarRenglonDiv`, y quitarse con `btnQuitarRenglonDiv`. Cada acción SHALL grabarse en el staging del renglón con una sola llamada al servidor (sin parámetros BLOB), y `GRILLA_DIVISION` (solo lectura) se recarga desde ese staging. Un artículo figura una sola vez por renglón.

#### Scenario: Agregar un artículo
- **WHEN** el usuario elige un artículo, ingresa un total mayor a 0 y presiona `btnAgregarRenglonDiv`
- **THEN** el artículo aparece en `GRILLA_DIVISION` con ese total

#### Scenario: Agregar un artículo que ya está
- **WHEN** el usuario agrega un artículo que ya figura en `GRILLA_DIVISION` con otro total
- **THEN** la fila de ese artículo queda con el total nuevo y no se duplica

#### Scenario: Total inválido
- **WHEN** el usuario presiona `btnAgregarRenglonDiv` sin artículo o con un total menor o igual a 0
- **THEN** se informa el error y `GRILLA_DIVISION` no cambia

#### Scenario: Quitar un artículo
- **WHEN** el usuario selecciona una fila de `GRILLA_DIVISION` y presiona `btnQuitarRenglonDiv`
- **THEN** la fila deja de aparecer en `GRILLA_DIVISION`

### Requirement: Bloqueo de renglones con dependencias
El sistema MUST impedir dividir un renglón de `DET_COMPROBANTES_PROVEEDORES` referenciado por `RELACIONES_COSTOS`, `CUENTAS_SECTORES`, `DET_COTIZACIONES_COMPRAS` o `ATRIBUTOS_DET_COTIZ_COMPRAS`, que pasó por el circuito de compras (`COD_CIRCUITO` no nulo), que tiene movimientos de stock (`HIST_MOVIMIENTOS_ARTICULOS` del mismo comprobante y artículo) o que tiene descuentos o recargos. Un renglón referenciado por `DET_COMPRO_PROV_COND_CC` (condicionales de centro de costo) MUST bloquearse solo si el comprobante está contabilizado. Si no lo está, la división SHALL permitirse y esas filas del renglón original se borran con él (FK en cascada), para regenerarse con el asiento de módulo.

#### Scenario: Renglón con centros de costo por condición
- **WHEN** el comprobante está contabilizado, el renglón seleccionado tiene filas en `DET_COMPRO_PROV_COND_CC` y el usuario intenta dividirlo
- **THEN** se informa que el renglón tiene dependencias y no puede dividirse, y no se modifica nada

#### Scenario: Renglón con centros de costo por condición en un comprobante no contabilizado
- **WHEN** el comprobante tiene `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` nulo, el renglón tiene filas en `DET_COMPRO_PROV_COND_CC` y no tiene otra dependencia
- **THEN** la división queda habilitada y, al confirmarla, el comprobante queda sin las filas de `DET_COMPRO_PROV_COND_CC` del renglón original

#### Scenario: Renglón que pasó por el circuito de compras
- **WHEN** el renglón tiene `COD_CIRCUITO` cargado
- **THEN** se informa que el renglón pasó por el circuito de compras y no puede dividirse

#### Scenario: Renglón con stock ingresado
- **WHEN** existe un registro en `HIST_MOVIMIENTOS_ARTICULOS` con el `COD_COMPROBANTE_PROVEEDOR` y el `COD_ARTICULO` del renglón
- **THEN** se informa que el artículo tiene movimientos de stock y no puede dividirse

#### Scenario: Renglón sin dependencias
- **WHEN** el renglón no tiene ninguna de las dependencias listadas
- **THEN** la división queda habilitada

### Requirement: El total de los renglones nuevos coincide con el original
La división MUST tener al menos 2 renglones destino, cada uno con artículo y total (IVA incluido) mayor a 0, y la suma de esos totales MUST ser exactamente igual al `TOTAL` del renglón original. Si no se cumple, no se graba.

#### Scenario: Suma distinta del original
- **WHEN** el renglón original tiene `TOTAL` 1000 y los destinos suman 999,99
- **THEN** se informa la diferencia y no se graba la división

#### Scenario: Un solo renglón destino
- **WHEN** el usuario confirma con un único artículo cargado en `GRILLA_DIVISION`
- **THEN** se informa que se necesitan al menos 2 artículos y no se graba

### Requirement: Misma cuenta de compra cuando el comprobante está contabilizado
Si el comprobante está contabilizado, cada artículo destino MUST tener el mismo `ARTICULOS.COD_CUENTA_COMPRA` que el artículo del renglón original. Si no está contabilizado (sin `ASIENTOS_MODULOS`, o con `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` nulo), no se aplica esta restricción.

#### Scenario: Artículo con otra cuenta y comprobante con asiento
- **WHEN** el comprobante tiene asiento contabilizado (`ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` no nulo) y un artículo destino tiene un `COD_CUENTA_COMPRA` distinto del original
- **THEN** se informa qué artículo no comparte la cuenta y no se graba la división

#### Scenario: Comprobante sin asiento
- **WHEN** el comprobante no tiene asiento y los artículos destino tienen cuentas distintas
- **THEN** la división se permite

#### Scenario: Asiento de módulo sin contabilizar y cuenta distinta
- **WHEN** el comprobante tiene `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` nulo y un artículo destino tiene otro `COD_CUENTA_COMPRA`
- **THEN** la división se permite

### Requirement: Cálculo de neto e impuestos por artículo destino
Para cada renglón destino el sistema SHALL calcular `NETO`, `IVA` e `IMPUESTO` a partir de su total con la alícuota de compra del artículo para el proveedor del comprobante, a la `FECHA` del comprobante, y mostrarlos en `GRILLA_DIVISION` antes de confirmar. Cada renglón SHALL cumplir `NETO + NO_GRAVADO + EXENTO + IVA + IMPUESTO + PERCEPCION_IVA + PERCEPCION_IMPUESTO = TOTAL`.

#### Scenario: Previsualizar el cálculo
- **WHEN** el usuario agregó los artículos con sus totales y presiona `btnCalcularDivision`
- **THEN** cada fila muestra el `NETO`, `IVA` e `IMPUESTO` calculados según el artículo

#### Scenario: Artículos con distinta alícuota
- **WHEN** un renglón de total 1160 se divide en un artículo con IVA 16% (total 580) y otro exento (total 580)
- **THEN** el primero queda con `NETO` 500 e `IVA` 80, el segundo con `EXENTO` 580 e `IVA` 0, y la suma de totales sigue siendo 1160

#### Scenario: Artículo sin alícuota de compra para el proveedor
- **WHEN** un artículo destino no tiene alícuota de compra configurada para el proveedor, no es exento ni no gravado, y el renglón original tiene base gravable
- **THEN** se informa qué artículo no tiene alícuota y no se calcula ni se graba la división

#### Scenario: Comprobante sin fecha de IVA
- **WHEN** el comprobante es una orden o una entrada de compra, sin `FECHA_IVA`
- **THEN** las alícuotas se toman a su `FECHA` y el IVA se calcula igual que en una factura

### Requirement: Reparto proporcional de conceptos no gravados y percepciones
El `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA` y `PERCEPCION_IMPUESTO` del renglón original SHALL repartirse entre los renglones destino en proporción a su total; el último renglón absorbe la diferencia de redondeo para que cada concepto sume exactamente lo del original.

#### Scenario: Percepción repartida
- **WHEN** el renglón original tiene `PERCEPCION_IVA` 30 y se divide en dos totales iguales
- **THEN** cada renglón nuevo queda con `PERCEPCION_IVA` 15

### Requirement: Reemplazo del renglón original
Al confirmar, el sistema SHALL borrar el renglón original de `DET_COMPROBANTES_PROVEEDORES` e insertar los renglones destino con `CANTIDAD` 1, `IMPORTE` igual a su base sin impuestos, `ORDEN` nuevos a continuación del máximo existente, copiando del original depósitos y apropiación, con el centro de costo de cada destino (ver "Centro de costo de los artículos destino"), y vaciar el staging de ese renglón; todo en una sola transacción. La cabecera de `COMPROBANTES_PROVEEDORES`, las cuotas y el crédito del proveedor no se modifican.

#### Scenario: División exitosa
- **WHEN** el usuario confirma una división válida
- **THEN** `GRIDARTICULOS` se recarga sin el renglón original y con los renglones nuevos, los totales de cabecera siguen iguales y el staging de la división queda vacío

#### Scenario: Falla en medio de la grabación
- **WHEN** falla la inserción de uno de los renglones destino o el borrado del asiento de módulo
- **THEN** no queda ningún cambio aplicado (el renglón original y el asiento de módulo siguen existiendo, y los destinos cargados siguen en el staging) y se muestra el error de la base con `BSAlert`

### Requirement: Período contable cerrado
La división MUST rechazarse si la `FECHA_CONTABLE` del comprobante cae en un período cerrado para el módulo de compras, igual que el resto de las modificaciones del formulario.

#### Scenario: Mes cerrado
- **WHEN** el comprobante tiene `FECHA_CONTABLE` en un mes cerrado contablemente
- **THEN** se informa "El comprobante no puede modificarse. El mes está cerrado contablemente." y no se graba

### Requirement: Comprobante contabilizado
Un comprobante de proveedor SHALL considerarse contabilizado cuando existe al menos una fila en `ASIENTOS_MODULOS` con su `COD_COMPROBANTE_PROVEEDOR` y `COD_ASIENTO_CONTABLE` no nulo. Si no tiene `ASIENTOS_MODULOS`, o todas sus filas tienen `COD_ASIENTO_CONTABLE` nulo, no está contabilizado. Que esté contabilizado no impide por sí solo dividir un renglón, pero hace que sus condicionales de centro de costo lo bloqueen (ver "Bloqueo de renglones con dependencias").

#### Scenario: Asiento de módulo pasado a la contabilidad
- **WHEN** el comprobante tiene una fila en `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` cargado
- **THEN** se considera contabilizado y la división de sus renglones sigue habilitada

#### Scenario: Asiento de módulo sin contabilizar
- **WHEN** el comprobante tiene `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` nulo
- **THEN** se considera no contabilizado

#### Scenario: Sin asiento de módulo
- **WHEN** el comprobante no tiene ninguna fila en `ASIENTOS_MODULOS`
- **THEN** se considera no contabilizado

### Requirement: Centro de costo de los artículos destino
`MODAL_DIVIDIR_RENGLON` SHALL tener el selector `selDivCentroCosto` (centros de costo de `CENTROS_COSTOS`), precargado con el `COD_CENTRO_COSTO` del renglón original al abrir y después de cada alta. `btnAgregarRenglonDiv` SHALL grabar el centro de costo elegido junto con el artículo, y `GRILLA_DIVISION` SHALL mostrarlo en la columna `CENTRO_COSTO`. Sin centro de costo elegido, el destino toma el del original.

#### Scenario: Destinos con centros de costo distintos
- **WHEN** en un comprobante no contabilizado el usuario agrega un artículo con el centro de costo ADMINISTRACION y otro con VENTAS, y confirma la división
- **THEN** cada renglón nuevo de `DET_COMPROBANTES_PROVEEDORES` queda con su `COD_CENTRO_COSTO` y `GRILLA_DIVISION` mostraba cada uno en `CENTRO_COSTO`

#### Scenario: Selector precargado
- **WHEN** el usuario abre la división de un renglón con centro de costo CENTRO
- **THEN** `selDivCentroCosto` muestra CENTRO

#### Scenario: Destino sin centro de costo elegido
- **WHEN** el usuario vacía `selDivCentroCosto` antes de agregar un artículo y confirma la división
- **THEN** ese renglón nuevo queda con el `COD_CENTRO_COSTO` del renglón original

#### Scenario: Centro de costo inexistente
- **WHEN** `PROC_SET_SEMI_DIV_RENG_PROV` recibe un `P_COD_CENTRO_COSTO` que no existe en `CENTROS_COSTOS`
- **THEN** devuelve `RESULTADO` 0 con un `MENSAJE_ERROR` que nombra el centro de costo y `GRILLA_DIVISION` no cambia

### Requirement: Centro de costo fijo en un comprobante contabilizado
Si el comprobante está contabilizado, `selDivCentroCosto` SHALL mostrarse deshabilitado con el centro de costo del original, y la base MUST ignorar el centro de costo recibido: todo renglón nuevo queda con el `COD_CENTRO_COSTO` del original.

#### Scenario: Selector deshabilitado
- **WHEN** el usuario abre la división de un renglón de un comprobante contabilizado
- **THEN** `selDivCentroCosto` aparece deshabilitado con el centro de costo del renglón original

#### Scenario: Centro de costo enviado igual
- **WHEN** en un comprobante contabilizado `PROC_SET_SEMI_DIV_RENG_PROV` recibe un `P_COD_CENTRO_COSTO` distinto del original y se confirma la división
- **THEN** `GRILLA_DIVISION` muestra el centro de costo del original y los renglones nuevos quedan con el `COD_CENTRO_COSTO` del original

### Requirement: Borrado del asiento de módulo sin contabilizar
Al confirmar una división sobre un comprobante no contabilizado, el sistema SHALL borrar en la misma transacción todas sus filas de `ASIENTOS_MODULOS`, con su detalle (`DET_ASIENTOS_MODULOS`, `DET_ASIENTOS_MOD_COND`) e imputaciones (`IMPUTACIONES_DET_MOD`). Se borran aunque no cambien la cuenta ni el centro de costo, y no se regenera ningún asiento. Un comprobante contabilizado conserva su asiento.

#### Scenario: Asiento de módulo sin contabilizar
- **WHEN** el comprobante tiene `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` nulo y el usuario confirma una división
- **THEN** el comprobante queda sin `ASIENTOS_MODULOS` ni `IMPUTACIONES_DET_MOD`, y el detalle muestra la división

#### Scenario: Comprobante contabilizado
- **WHEN** el comprobante está contabilizado y el usuario confirma una división
- **THEN** su `ASIENTOS_MODULOS` y sus `IMPUTACIONES_DET_MOD` quedan sin cambios

#### Scenario: Comprobante sin asiento de módulo
- **WHEN** el comprobante no tiene `ASIENTOS_MODULOS` y el usuario confirma una división
- **THEN** la división se graba sin tocar ninguna tabla de asientos
