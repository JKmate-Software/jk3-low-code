# Spec Delta

## ADDED Requirements

### Requirement: Los sobrantes de recibos que quedaron en la cuenta de clientes restan de la cartera
`PROC_CUENTAS_X_COBRAR_PLENITUD` SHALL devolver cada movimiento de `MOVIMIENTOS_FONDOS` con `SALDOS_A_FAVOR.SALDO`
distinto de 0 y fecha hasta `P_FECHA_CORTE` con `A_CUENTA` y `SALDO` iguales a `0 - SALDOS_A_FAVOR.SALDO`, cuando su
asiento (`COD_ASIENTO_CONTABLE`) acredita la cuenta 13050501 y no acredita la 23802001.

#### Scenario: Recibo con todo el importe en la 13050501
- **WHEN** el recibo X-0010-00301895 tiene `SALDOS_A_FAVOR.SALDO` 520.600 y su asiento acredita solo la 13050501
- **THEN** su fila trae `A_CUENTA` y `SALDO` -520.600

#### Scenario: Control de clientes
- **WHEN** se corre `PROC_GEN_CONTROL_INFORMES` con `P_ES_CLIENTE = 1` a la fecha del día y un tercero sin facturas
  pendientes tiene como único saldo contable el sobrante de un recibo en la 13050501
- **THEN** su `CUENTAS_POR_COBRAR` es igual a `SALDOS_3RO` y `DIFERENCIA_CUENTAS_POR_COBRAR` es 0

### Requirement: Los sobrantes que no están en la cuenta de clientes no se listan
`PROC_CUENTAS_X_COBRAR_PLENITUD` SHALL NOT devolver los movimientos de `MOVIMIENTOS_FONDOS` con saldo a favor cuyo
asiento acredita la cuenta 23802001, no acredita la 13050501, o que no tienen asiento contable.

#### Scenario: Sobrante en Reintegros por pagar
- **WHEN** el asiento del recibo R-1012-00017509 acredita 3.482.000 en la 13050501 y 5.272.525 en la 23802001
- **THEN** el resultado no incluye una fila para ese recibo

#### Scenario: Recibo sin asiento
- **WHEN** un recibo con saldo a favor tiene `COD_ASIENTO_CONTABLE` NULL
- **THEN** el resultado no incluye una fila para ese recibo

### Requirement: Los recibos consumidos o revertidos no se listan
`PROC_CUENTAS_X_COBRAR_PLENITUD` SHALL NOT devolver los movimientos de `MOVIMIENTOS_FONDOS` cuyo `SALDOS_A_FAVOR.SALDO`
es 0 ni los que tienen un movimiento de reversión (`COD_MOVIMIENTO_REVERTIDO`) con fecha hasta `P_FECHA_CORTE`.

#### Scenario: Sobrante aplicado por completo
- **WHEN** un recibo tiene `SALDOS_A_FAVOR.SALDO` 0
- **THEN** el resultado no incluye una fila para ese recibo

#### Scenario: Recibo revertido antes del corte
- **WHEN** un recibo con saldo a favor tiene su reversión con fecha igual o anterior a `P_FECHA_CORTE`
- **THEN** el resultado no incluye una fila para ese recibo

#### Scenario: Recibo no revertido
- **WHEN** un recibo con sobrante en la 13050501 tiene `COD_MOVIMIENTO_REVERTIDO` NULL
- **THEN** el resultado incluye su fila
