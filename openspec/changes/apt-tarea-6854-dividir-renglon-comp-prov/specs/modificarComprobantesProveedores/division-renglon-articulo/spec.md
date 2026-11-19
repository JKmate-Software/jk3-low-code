# Spec Delta

## Purpose

Permite repartir un renglón de artículo de un comprobante de proveedor ya cargado entre varios artículos, sin anular el comprobante y sin alterar sus totales, cuotas ni asiento contable.

## ADDED Requirements

### Requirement: Acción Dividir sobre un renglón de artículo
El formulario `abm/modificarComprobantesProveedores` SHALL ofrecer un botón `btnDividirRenglon` que, con un único renglón seleccionado en `GRIDARTICULOS`, abre el modal `MODAL_DIVIDIR_RENGLON` mostrando el artículo, detalle y `TOTAL` del renglón original y una grilla `GRILLA_DIVISION` para cargar los artículos destino.

#### Scenario: Abrir la división con un renglón seleccionado
- **WHEN** el usuario selecciona un renglón de `GRIDARTICULOS` y presiona `btnDividirRenglon`
- **THEN** se abre `MODAL_DIVIDIR_RENGLON` con el `COD_ARTICULO`, `DETALLE` y `TOTAL` del renglón y `GRILLA_DIVISION` vacía

#### Scenario: Sin renglón seleccionado
- **WHEN** el usuario presiona `btnDividirRenglon` sin un renglón seleccionado en `GRIDARTICULOS`, o sin comprobante cargado
- **THEN** se muestra un `BSAlert` indicando que debe seleccionar un renglón y no se abre el modal

### Requirement: Bloqueo de renglones con dependencias
El sistema MUST impedir dividir un renglón de `DET_COMPROBANTES_PROVEEDORES` referenciado por `DET_COMPRO_PROV_COND_CC`, `RELACIONES_COSTOS`, `CUENTAS_SECTORES`, `DET_COTIZACIONES_COMPRAS` o `ATRIBUTOS_DET_COTIZ_COMPRAS`, que pasó por el circuito de compras (`COD_CIRCUITO` no nulo), que tiene movimientos de stock (`HIST_MOVIMIENTOS_ARTICULOS` del mismo comprobante y artículo) o que tiene descuentos o recargos.

#### Scenario: Renglón con centros de costo por condición
- **WHEN** el renglón seleccionado tiene filas en `DET_COMPRO_PROV_COND_CC` y el usuario intenta dividirlo
- **THEN** se informa que el renglón tiene dependencias y no puede dividirse, y no se modifica nada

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
- **WHEN** el usuario confirma con un único renglón en `GRILLA_DIVISION`
- **THEN** se informa que se necesitan al menos 2 artículos y no se graba

### Requirement: Misma cuenta de compra cuando el comprobante tiene asiento
Si el comprobante tiene un asiento no anulado en `ASIENTOS_MODULOS`, cada artículo destino MUST tener el mismo `ARTICULOS.COD_CUENTA_COMPRA` que el artículo del renglón original. Si el comprobante no tiene asiento, no se aplica esta restricción.

#### Scenario: Artículo con otra cuenta y comprobante con asiento
- **WHEN** el comprobante tiene asiento y un artículo destino tiene un `COD_CUENTA_COMPRA` distinto del original
- **THEN** se informa qué artículo no comparte la cuenta y no se graba la división

#### Scenario: Comprobante sin asiento
- **WHEN** el comprobante no tiene asiento y los artículos destino tienen cuentas distintas
- **THEN** la división se permite

### Requirement: Cálculo de neto e impuestos por artículo destino
Para cada renglón destino el sistema SHALL calcular `NETO`, `IVA` e `IMPUESTO` a partir de su total con la alícuota de compra del artículo para el proveedor del comprobante, a la `FECHA_IVA` del comprobante, y mostrarlos en `GRILLA_DIVISION` antes de confirmar. Cada renglón SHALL cumplir `NETO + NO_GRAVADO + EXENTO + IVA + IMPUESTO + PERCEPCION_IVA + PERCEPCION_IMPUESTO = TOTAL`.

#### Scenario: Previsualizar el cálculo
- **WHEN** el usuario carga los artículos y totales en `GRILLA_DIVISION` y presiona `btnCalcularDivision`
- **THEN** cada fila muestra el `NETO`, `IVA` e `IMPUESTO` calculados según el artículo

#### Scenario: Artículos con distinta alícuota
- **WHEN** un renglón de total 1160 se divide en un artículo con IVA 16% (total 580) y otro exento (total 580)
- **THEN** el primero queda con `NETO` 500 e `IVA` 80, el segundo con `EXENTO` 580 e `IVA` 0, y la suma de totales sigue siendo 1160

### Requirement: Reparto proporcional de conceptos no gravados y percepciones
El `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA` y `PERCEPCION_IMPUESTO` del renglón original SHALL repartirse entre los renglones destino en proporción a su total; el último renglón absorbe la diferencia de redondeo para que cada concepto sume exactamente lo del original.

#### Scenario: Percepción repartida
- **WHEN** el renglón original tiene `PERCEPCION_IVA` 30 y se divide en dos totales iguales
- **THEN** cada renglón nuevo queda con `PERCEPCION_IVA` 15

### Requirement: Reemplazo del renglón original
Al confirmar, el sistema SHALL borrar el renglón original de `DET_COMPROBANTES_PROVEEDORES` e insertar los renglones destino con `CANTIDAD` 1, `IMPORTE` igual a su base sin impuestos, `ORDEN` nuevos a continuación del máximo existente, y copiando del original depósitos, centro de costo y apropiación; todo en una sola transacción. La cabecera de `COMPROBANTES_PROVEEDORES`, las cuotas y el crédito del proveedor no se modifican.

#### Scenario: División exitosa
- **WHEN** el usuario confirma una división válida
- **THEN** `GRIDARTICULOS` se recarga sin el renglón original y con los renglones nuevos, y los totales de cabecera siguen iguales

#### Scenario: Falla en medio de la grabación
- **WHEN** falla la inserción de uno de los renglones destino
- **THEN** no queda ningún cambio aplicado (el renglón original sigue existiendo) y se muestra el `MENSAJE_ERROR`

### Requirement: Período contable cerrado
La división MUST rechazarse si la `FECHA_CONTABLE` del comprobante cae en un período cerrado para el módulo de compras, igual que el resto de las modificaciones del formulario.

#### Scenario: Mes cerrado
- **WHEN** el comprobante tiene `FECHA_CONTABLE` en un mes cerrado contablemente
- **THEN** se informa "El comprobante no puede modificarse. El mes está cerrado contablemente." y no se graba
