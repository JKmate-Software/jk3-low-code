# cuentas_por_cobrar_plenitud/exportacion-cuentas-por-cobrar Specification

## Purpose

Define qué datos trae el Excel que exporta Cuentas por Cobrar Plenitud (`btnExportar` /
`BTNEXPORTAR_CLICK`, sobre el webservice y procedure `PROC_CUENTAS_X_COBRAR_PLENITUD`), para que el
usuario identifique cada comprobante pendiente al revisar la cartera a una fecha de corte.

## Requirements

### Requirement: Columna de observaciones del comprobante en el Excel
`PROC_CUENTAS_X_COBRAR_PLENITUD` SHALL devolver la columna `OBSERVACIONES` (texto de hasta 1000
caracteres) en todas sus filas, y el Excel que genera `BTNEXPORTAR_CLICK` SHALL incluirla. En las filas
que provienen de la tabla `COMPROBANTES` (facturas, notas de crédito y de débito con crédito o con
cuotas periódicas, y comprobantes con saldo a favor), `OBSERVACIONES` SHALL contener
`COMPROBANTES.OBSERVACIONES` de ese mismo comprobante (`COD_TALONARIO` + `NRO_COMPROBANTE`). En las
filas que provienen de `MOVIMIENTOS_FONDOS` SHALL ser NULL.

#### Scenario: Factura con observaciones
- **WHEN** el usuario exporta con una fecha de corte que incluye una factura pendiente cuyo
  `COMPROBANTES.OBSERVACIONES` es "Fallecida: ROSMIRA DEL SOCO..."
- **THEN** la fila de esa factura en el Excel trae ese mismo texto en la columna `OBSERVACIONES`

#### Scenario: Factura de cuotas periódicas
- **WHEN** la exportación incluye una factura de cuotas periódicas (`COD_CREDITO` NULL) con
  observaciones cargadas
- **THEN** su fila trae `COMPROBANTES.OBSERVACIONES` de esa factura en `OBSERVACIONES`

#### Scenario: Comprobante con saldo a favor
- **WHEN** la exportación incluye un comprobante con saldo a favor (`SALDOS_A_FAVOR` por
  `COD_TALONARIO` + `NRO_COMPROBANTE`)
- **THEN** su fila trae `COMPROBANTES.OBSERVACIONES` de ese comprobante en `OBSERVACIONES`

#### Scenario: Movimiento de fondos con saldo a favor
- **WHEN** la exportación incluye un movimiento de `MOVIMIENTOS_FONDOS` con saldo a favor
- **THEN** su fila trae `OBSERVACIONES` vacía

#### Scenario: Comprobante sin observaciones después de uno con observaciones
- **WHEN** en el resultado una fila de un comprobante sin observaciones sigue a otra con observaciones
- **THEN** la fila sin observaciones trae `OBSERVACIONES` vacía, sin repetir el texto de la anterior

#### Scenario: Observaciones de más de 1000 caracteres
- **WHEN** un comprobante tiene en `COMPROBANTES.OBSERVACIONES` un texto de más de 1000 caracteres
- **THEN** la exportación no falla y `OBSERVACIONES` trae los primeros 1000 caracteres

### Requirement: El resto del Excel no cambia
Agregar `OBSERVACIONES` SHALL NOT cambiar las filas ni el valor de las demás columnas que
`PROC_CUENTAS_X_COBRAR_PLENITUD` devuelve hoy en Plenitud (`CLIENTE`, `NRO_DOCUMENTO`, `FECHA`,
`FECHA_VENCIMIENTO`, `TIPO_COMPROBANTE`, `TALONARIO`, `NRO_COMPROBANTE`, `CONCEPTO`, `NETO`, `IVA`,
`TOTAL`, `PAGADO`, `A_CUENTA`, `SALDO`, `COD_CLIENTE`, `COD_TALONARIO`, `COD_CREDITO`,
`COD_MOVIMIENTO_FONDO`, `COD_CONFIGURACION`) para los mismos parámetros.

#### Scenario: Mismo resultado antes y después
- **WHEN** se ejecuta `PROC_CUENTAS_X_COBRAR_PLENITUD` con la misma fecha de corte y el mismo
  `P_COD_CLIENTE` antes y después del cambio
- **THEN** devuelve la misma cantidad de filas y los mismos valores en todas las columnas excepto la
  nueva `OBSERVACIONES`

#### Scenario: CONCEPTO se mantiene
- **WHEN** una factura tiene `COMPROBANTES.CONCEPTO` NULL y observaciones cargadas
- **THEN** la columna `CONCEPTO` sigue viniendo vacía y el texto aparece solo en `OBSERVACIONES`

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
