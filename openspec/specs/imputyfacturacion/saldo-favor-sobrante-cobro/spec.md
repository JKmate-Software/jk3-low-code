# imputyfacturacion/saldo-favor-sobrante-cobro Specification

## Purpose

Registrar como saldo a favor del cliente, en el mismo cobro de `abm/imputyfacturacion`, el importe recibido que
excede lo imputado a las cuotas (por ejemplo, un cheque de importe fijo).

## Requirements

### Requirement: Movimiento de fondos por el importe recibido
Con saldo a favor mayor a cero, `abm/imputyfacturacion` SHALL abrir el movimiento de fondos del cobro por el
total a cancelar más el saldo a favor, y enviar ese saldo a `setProcesarPagosYF` en el parámetro
`IMPORTE_SALDO_A_FAVOR`. Sin saldo a favor, el movimiento se abre por el total a cancelar, como hoy.

#### Scenario: Cobro con cheque mayor a la deuda
- **WHEN** las cuotas suman 850, el saldo a favor es 150 y el operador confirma el cobro
- **THEN** el movimiento de fondos se abre por 1000 y, al grabarlo, `setProcesarPagosYF` recibe
  `IMPORTE_SALDO_A_FAVOR` = 150

### Requirement: Registro del saldo a favor al grabar
`PROC_PROCESAR_PAGOS_YF`, con `IMPORTE_SALDO_A_FAVOR` mayor a cero, SHALL registrar después de grabar el
movimiento un saldo a favor del cliente (`SALDOS_A_FAVOR`) por ese importe, asociado al movimiento de fondos y
a su comprobante, vía `PROC_INSERTA_SALDO_A_FAVOR`, en la misma transacción del cobro.

#### Scenario: Saldo a favor generado
- **WHEN** se graba un cobro con cuotas por 850 y `IMPORTE_SALDO_A_FAVOR` = 150 con un movimiento de 1000
- **THEN** las cuotas quedan imputadas por 850 y existe en `SALDOS_A_FAVOR` una fila del cliente con
  `MONTO` y `SALDO` 150 asociada a ese `COD_MOVIMIENTO_FONDO`

#### Scenario: Falla el registro del saldo
- **WHEN** `PROC_INSERTA_SALDO_A_FAVOR` devuelve `RESULTADO = 0`
- **THEN** `PROC_PROCESAR_PAGOS_YF` lanza `EX_SALDO_FAVOR_COBRO` con el mensaje recibido, no queda nada
  grabado del cobro y el formulario muestra el error

#### Scenario: Sin saldo a favor
- **WHEN** `IMPORTE_SALDO_A_FAVOR` no se envía o vale 0
- **THEN** no se crea ninguna fila en `SALDOS_A_FAVOR` y el cobro se procesa igual que antes del cambio

### Requirement: Saldo a favor solo con un cobro nuevo
`PROC_PROCESAR_PAGOS_YF` SHALL devolver `RESULTADO = 0` con `ERROR`, sin grabar nada, si recibe
`IMPORTE_SALDO_A_FAVOR` negativo, o mayor a cero sin un `COD_MOVIMIENTO_FONDO` presente en
`SEMI_MOVIMIENTOS_FONDOS` (pago con un saldo a favor existente).

#### Scenario: Importe negativo
- **WHEN** llega `IMPORTE_SALDO_A_FAVOR` = -10
- **THEN** el SP devuelve `RESULTADO = 0` y un `ERROR` que lo indica, sin grabar nada

#### Scenario: Pago con saldo existente
- **WHEN** llega `IMPORTE_SALDO_A_FAVOR` = 50 y `COD_MOVIMIENTO_FONDO` es el de un saldo a favor ya grabado
- **THEN** el SP devuelve `RESULTADO = 0` y un `ERROR` que indica que el saldo a favor solo se genera con un
  cobro nuevo, sin grabar nada
