# propuesta-comprobante-generado Specification

## Purpose

Define qué propuesta comercial queda asociada a lo que genera el proceso de imputación y facturación —el comprobante de factura y el movimiento de fondo de la corrida—, tomándola de las cuotas que el operador efectivamente imputó, y qué hacer cuando esas cuotas no pertenecen todas a la misma propuesta.

## ADDED Requirements

### Requirement: Propuesta del comprobante tomada de las cuotas imputadas
El sistema SHALL grabar en `COMPROBANTES.COD_PROPUESTA` del comprobante de factura (FC) generado la propuesta de las cuotas efectivamente imputadas en esa corrida, resolviéndola a partir de las filas de `SEMI_PAGOS_MOSTRADOR` con `SELECCION = 1` para el `COD_TRANSACCION` de la corrida. La propuesta del buscador con el que el operador llegó al cliente NO SHALL usarse como fuente de este dato.

#### Scenario: Todas las cuotas imputadas son de una misma propuesta
- **WHEN** `PROC_PROCESAR_PAGOS_YF` emite una factura y las filas de `SEMI_PAGOS_MOSTRADOR` con `SELECCION = 1` de esa `COD_TRANSACCION` tienen un único valor distinto de `COD_PROPUESTA`
- **THEN** el comprobante insertado por `PROC_CREAR_FACT_DE_TALON_TRANS` queda con ese valor en `COMPROBANTES.COD_PROPUESTA`

#### Scenario: El operador llegó al cliente buscando por propuesta
- **WHEN** el operador buscó al cliente con el browser `consComerPropuestaParcela` y luego imputó cuotas de esa misma propuesta
- **THEN** el comprobante queda con el `COD_PROPUESTA` de las cuotas imputadas, que en este caso coincide con la propuesta buscada

#### Scenario: El operador llegó al cliente sin buscar por propuesta
- **WHEN** el operador buscó al cliente por otro criterio (sin pasar por el browser de propuesta) e imputó cuotas que sí tienen propuesta asociada
- **THEN** el comprobante queda igualmente con el `COD_PROPUESTA` de esas cuotas: el dato no depende del camino de búsqueda usado

### Requirement: Propuesta del movimiento de fondo de la corrida
El sistema SHALL grabar la misma propuesta derivada de las cuotas imputadas en `MOVIMIENTOS_FONDOS.COD_PROPUESTA` del movimiento de fondo que la corrida recibe en el parámetro `COD_MOVIMIENTO_FONDO`. Esta asociación SHALL resolverse con independencia de que la corrida emita o no una factura, porque el movimiento de fondo existe en toda corrida, incluidas las de imputación pura y las que solo generan NC/ND.

#### Scenario: La corrida emite factura
- **WHEN** la corrida emite una factura y las cuotas imputadas tienen un único valor distinto de `COD_PROPUESTA`
- **THEN** tanto `COMPROBANTES.COD_PROPUESTA` del comprobante generado como `MOVIMIENTOS_FONDOS.COD_PROPUESTA` del movimiento de fondo de la corrida quedan con ese valor

#### Scenario: La corrida no emite factura
- **WHEN** la corrida es una imputación pura o solo genera NC/ND, y las cuotas imputadas tienen un único valor distinto de `COD_PROPUESTA`
- **THEN** `MOVIMIENTOS_FONDOS.COD_PROPUESTA` del movimiento de fondo queda igualmente con ese valor, aunque no haya ningún comprobante de factura al que asociar la propuesta

#### Scenario: La corrida se paga con saldo a favor
- **WHEN** la corrida se cancela con un saldo a favor y por eso llega sin `COD_MOVIMIENTO_FONDO`
- **THEN** no se actualiza ningún movimiento de fondo, el proceso se completa normalmente sin error, y el comprobante de factura —si la corrida emitió uno— queda con su propuesta igual que en cualquier otra corrida

### Requirement: Corrida que mezcla propuestas distintas
El sistema SHALL dejar en NULL tanto `COMPROBANTES.COD_PROPUESTA` como `MOVIMIENTOS_FONDOS.COD_PROPUESTA` cuando las cuotas imputadas en una misma corrida pertenecen a más de una propuesta distinta, en lugar de elegir una de ellas arbitrariamente. El proceso de imputación y facturación SHALL completarse normalmente en ese caso.

#### Scenario: Cuotas de dos propuestas distintas en la misma corrida
- **WHEN** las filas de `SEMI_PAGOS_MOSTRADOR` con `SELECCION = 1` de esa `COD_TRANSACCION` tienen dos o más valores distintos de `COD_PROPUESTA`
- **THEN** el comprobante generado queda con `COMPROBANTES.COD_PROPUESTA` en NULL y el movimiento de fondo con `MOVIMIENTOS_FONDOS.COD_PROPUESTA` en NULL, la facturación y la imputación se completan igual, y no se muestra ningún mensaje de error ni advertencia al operador

#### Scenario: Cuotas sin propuesta asociada
- **WHEN** las cuotas imputadas no tienen ninguna propuesta asociada
- **THEN** el comprobante generado y el movimiento de fondo quedan los dos con su `COD_PROPUESTA` en NULL y el proceso se completa normalmente, igual que hoy

### Requirement: Compatibilidad del contrato de `PROC_PROCESAR_PAGOS_YF`
El sistema SHALL conservar sin cambios la firma de `PROC_PROCESAR_PAGOS_YF` — sus mismos parámetros de entrada, incluido `COD_PROPUESTA`, y sus mismos campos de resultado — de modo que ningún consumidor existente necesite modificarse por este cambio.

#### Scenario: El webservice existente sigue funcionando sin cambios
- **WHEN** el webservice `setProcesarPagosYF` invoca `PROC_PROCESAR_PAGOS_YF` con el mismo conjunto de parámetros que envía hoy
- **THEN** la llamada resuelve sin error y devuelve los mismos campos de resultado que antes (`NRO_COMPROBANTE_FAC`, `NRO_COMPROBANTE_NC`, `NRO_COMPROBANTE_ND`, `COD_TALONARIO_FACTURACION`, `NRO_COMPROBANTE_FACTURACION`, `ERROR`), sin que haga falta agregar, quitar ni renombrar ningún parámetro

#### Scenario: El parámetro de entrada ya no decide el valor grabado
- **WHEN** el llamador envía un valor cualquiera en el parámetro de entrada `COD_PROPUESTA`
- **THEN** ese valor se ignora a los efectos de `COMPROBANTES.COD_PROPUESTA` y de `MOVIMIENTOS_FONDOS.COD_PROPUESTA`, que se resuelven siempre desde las cuotas imputadas, para que el dato tenga una única fuente de verdad
