# Spec Delta

## MODIFIED Requirements

### Requirement: El SP rechaza un movimiento que no coincide con lo imputado
`PROC_PROCESAR_PAGOS_YF`, cuando recibe un `COD_MOVIMIENTO_FONDO` que todavía figura en `SEMI_MOVIMIENTOS_FONDOS`, SHALL comparar la suma de `DEBE` y la de `HABER` de `SEMI_DET_MOVIMIENTOS_FONDOS` con la suma de `CANCELA` de `SEMI_PAGOS_MOSTRADOR` con `SELECCION = 1` de la `COD_TRANSACCION` más `IMPORTE_SALDO_A_FAVOR` (0 si no llega). Si alguna difiere en más de 0.005, SHALL devolver una fila con `RESULTADO = 0` y `ERROR` con ambos importes, sin grabar ni modificar nada.

#### Scenario: Cobro mayor a lo imputado
- **WHEN** las cuotas seleccionadas de la transacción suman `CANCELA` = 1000.00, no llega `IMPORTE_SALDO_A_FAVOR` y el movimiento semi tiene Debe y Haber por 1200.00
- **THEN** `PROC_PROCESAR_PAGOS_YF` devuelve `RESULTADO = 0` y un `ERROR` que informa el total del movimiento (1200.00) y el importe a imputar (1000.00)
- **AND** no se graba el movimiento en `MOVIMIENTOS_FONDOS`, no se emiten factura, nota de crédito ni nota de débito, y no se modifican `CUOTAS`, `CUOTAS_PERIODICAS` ni `SALDOS_A_FAVOR`
- **AND** `abm/imputyfacturacion` muestra ese `ERROR` con `BSAlert`

#### Scenario: Cobro mayor a lo imputado con saldo a favor declarado
- **WHEN** las cuotas seleccionadas suman `CANCELA` = 1000.00, llega `IMPORTE_SALDO_A_FAVOR` = 200.00 y el movimiento semi tiene Debe y Haber por 1200.00
- **THEN** la validación pasa y el SP sigue con el proceso (graba el movimiento, factura, imputa 1000.00 y registra el saldo a favor de 200.00)

#### Scenario: Saldo a favor declarado que no cierra
- **WHEN** las cuotas suman 1000.00, llega `IMPORTE_SALDO_A_FAVOR` = 100.00 y el movimiento semi tiene Debe y Haber por 1200.00
- **THEN** el SP devuelve `RESULTADO = 0` con un `ERROR` que informa el total del movimiento (1200.00), el importe a imputar (1000.00) y el saldo a favor (100.00), y no graba nada

#### Scenario: Cobro menor a lo imputado
- **WHEN** las cuotas seleccionadas suman `CANCELA` = 1000.00 y el movimiento semi tiene Debe y Haber por 800.00
- **THEN** el SP devuelve `RESULTADO = 0` con el `ERROR` correspondiente y no graba nada

#### Scenario: Debe y Haber descuadrados
- **WHEN** las cuotas seleccionadas suman 1000.00, el Debe del movimiento suma 1000.00 y el Haber 900.00
- **THEN** el SP devuelve `RESULTADO = 0` con el `ERROR` correspondiente y no graba nada

#### Scenario: Movimiento que coincide
- **WHEN** las cuotas seleccionadas suman `CANCELA` = 1000.00 y el movimiento semi tiene Debe y Haber por 1000.00
- **THEN** el SP sigue con el proceso actual (graba el movimiento, factura e imputa) sin cambios de comportamiento
