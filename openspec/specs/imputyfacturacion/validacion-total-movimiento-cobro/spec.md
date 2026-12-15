# imputyfacturacion/validacion-total-movimiento-cobro Specification

## Purpose

Garantiza desde la base de datos que el movimiento de fondos de un cobro de imputación y facturación coincida exactamente con el importe que se imputa a las cuotas, aunque la validación del formulario se saltee o falle.

## Requirements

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

### Requirement: Casos en que el SP no aplica la validación del total
`PROC_PROCESAR_PAGOS_YF` SHALL omitir la validación del total del movimiento cuando `COD_MOVIMIENTO_FONDO` es nulo, cuando no existe en `SEMI_MOVIMIENTOS_FONDOS` (pago con saldo a favor, que reutiliza un movimiento ya grabado) o cuando está activo el precompilador `PRJ_SANAGUS_TUC` (promociones, cuyo descuento no se registra en `SEMI_PAGOS_MOSTRADOR`).

#### Scenario: Pago con saldo a favor
- **WHEN** `abm/imputyfacturacion` cancela cuotas con un saldo a favor y llama a `setProcesarPagosYF` con `COD_MOVIMIENTO_FONDO` igual al movimiento original del saldo (`COD_MOVIMIENTO_FONDO_A_FAVOR`), que ya no está en `SEMI_MOVIMIENTOS_FONDOS`
- **THEN** el SP no valida el total y procesa el pago como hasta ahora

#### Scenario: Instalación con promociones
- **WHEN** en `TABLA_PRECOMPILADORES` existe `PRJ_SANAGUS_TUC` y el movimiento semi tiene un total distinto de Σ `CANCELA` por el descuento de la promoción
- **THEN** el SP no valida el total y procesa el pago como hasta ahora
