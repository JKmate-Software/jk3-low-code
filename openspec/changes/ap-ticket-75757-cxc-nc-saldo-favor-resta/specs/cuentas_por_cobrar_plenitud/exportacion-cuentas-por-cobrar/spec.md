# Spec Delta

## ADDED Requirements

### Requirement: Las notas de crédito con saldo a favor restan de la cartera
`PROC_CUENTAS_X_COBRAR_PLENITUD` SHALL devolver cada comprobante con saldo a favor pendiente
(`SALDOS_A_FAVOR.SALDO` distinto de 0, por `COD_TALONARIO` + `NRO_COMPROBANTE`) con `A_CUENTA` y `SALDO`
iguales a `0 - SALDOS_A_FAVOR.SALDO`, de modo que la suma de `SALDO` por cliente lo descuente.

#### Scenario: NC sin aplicar
- **WHEN** una NC de 7.370.001 tiene `SALDOS_A_FAVOR.SALDO` 7.370.001 y fecha anterior a `P_FECHA_CORTE`
- **THEN** su fila trae `A_CUENTA` y `SALDO` -7.370.001

#### Scenario: NC aplicada en parte
- **WHEN** una NC de 58.453 tiene `SALDOS_A_FAVOR.SALDO` 14.845
- **THEN** su fila trae `TOTAL` -58.453 y `SALDO` -14.845

#### Scenario: Control de clientes
- **WHEN** se corre `PROC_GEN_CONTROL_INFORMES` con `P_ES_CLIENTE = 1` y un tercero tiene facturas
  pendientes y una NC con saldo a favor
- **THEN** su `CUENTAS_POR_COBRAR` es el saldo de las facturas menos el saldo a favor de la NC

### Requirement: Las notas de crédito consumidas no se listan
`PROC_CUENTAS_X_COBRAR_PLENITUD` SHALL NOT devolver los comprobantes cuyo `SALDOS_A_FAVOR.SALDO` es 0.

#### Scenario: NC aplicada por completo
- **WHEN** la NC C-0104-00015765 tiene `SALDOS_A_FAVOR.SALDO` 0 y se exporta con una fecha de corte posterior
- **THEN** el resultado no incluye una fila de saldo a favor para esa NC

#### Scenario: Los totales no cambian por la exclusión
- **WHEN** se comparan los resultados antes y después de excluir las NC con saldo 0
- **THEN** la suma de `SALDO` no varía por esa exclusión

### Requirement: A_CUENTA no se arrastra a las facturas de cuotas periódicas
Las filas de facturas de cuotas periódicas (`COD_CONFIGURACION` no nulo) que devuelve
`PROC_CUENTAS_X_COBRAR_PLENITUD` SHALL traer `A_CUENTA` 0, sin heredar el valor de una fila anterior.

#### Scenario: Cuota periódica después de una NC con saldo
- **WHEN** el resultado incluye una NC con saldo a favor y después una factura de cuotas periódicas
- **THEN** la fila de la factura trae `A_CUENTA` 0
