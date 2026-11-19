# movimientos_fondos/total-movimiento-exacto Specification

## Purpose

Garantiza que un movimiento de fondos abierto desde otro formulario con un total informado se grabe exactamente por ese total, sin cobros ni pagos por más o por menos.

## Requirements

### Requirement: Debe y Haber iguales al total informado por el llamador
En `abm/movimientosfondos` (1002011621), cuando el formulario llamador informa `movFondo.Total` mayor a 0, `DatosValidosParaGrabar()` del evento `FORM_SCRIPTS` SHALL permitir grabar solo si la suma de `IMPORTE` de `GRILLA_CUENTAS_DEBITAR` y la de `GRILLA_CUENTAS_ACREDITAR`, redondeadas a 2 decimales, son ambas exactamente iguales a `movFondo.Total` redondeado a 2 decimales. Si no se cumple, SHALL mostrar un `BSAlert` con el monto correcto y cancelar la grabación.

#### Scenario: Importe mayor al total informado
- **WHEN** `abm/imputyfacturacion` abre `abm/movimientosfondos` con `movFondo.Total` = 1000.00 y el usuario carga 1200.00 en el Debe y 1200.00 en el Haber
- **THEN** se muestra un `BSAlert` indicando que el Debe no coincide con el total y que el monto correcto es 1000
- **AND** no se graba el movimiento ni se llama a la función `FUNCION_DESPUES_GUARDAR` del llamador

#### Scenario: Importe menor al total informado
- **WHEN** el llamador informa `movFondo.Total` = 1000.00 y el usuario carga 800.00 en el Debe y 800.00 en el Haber
- **THEN** se muestra un `BSAlert` indicando que el Debe no coincide con el total y que el monto correcto es 1000
- **AND** no se graba el movimiento

#### Scenario: Debe y Haber distintos entre sí
- **WHEN** el llamador informa `movFondo.Total` = 1000.00, el Debe suma 1000.00 y el Haber suma 900.00
- **THEN** se muestra un `BSAlert` indicando que el Haber no coincide con el total y que el monto correcto es 1000
- **AND** no se graba el movimiento

#### Scenario: Importe exacto
- **WHEN** el llamador informa `movFondo.Total` = 1000.00 y el Debe y el Haber suman 1000.00 cada uno, repartidos en varias cuentas
- **THEN** la validación del total no bloquea y la grabación sigue con el resto de las validaciones

#### Scenario: Diferencias de punto flotante
- **WHEN** el llamador informa `movFondo.Total` = 452.21 y el Debe suma 452.2099999999999 por acumulación en punto flotante
- **THEN** la comparación a 2 decimales lo toma como igual y no bloquea

### Requirement: Sin total informado se mantiene la validación de saldo
Cuando `movFondo.Total` no viene informado, es nulo, no es numérico o es menor o igual a 0, `DatosValidosParaGrabar()` SHALL seguir exigiendo, como hasta ahora, que el saldo del movimiento sea 0.

#### Scenario: Movimiento manual desbalanceado
- **WHEN** el usuario abre `abm/movimientosfondos` desde el menú (sin `movFondo.Total`) y graba con Debe 500 y Haber 400
- **THEN** se muestra "El movimiento de fondo no esta balanceado" o "El saldo del movimiento es diferente de cero", según el signo del saldo, y no se graba
