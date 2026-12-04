# exportador_excel/integracion-saldo-clientes-contado Specification

## Purpose

Permite a contabilidad explicar el saldo de la cuenta 1.1.06.004.001 CLIENTES CONTADO por crédito y contrato:
desde el exportador Excel se listan las líneas contables de la cuenta con el saldo del crédito y los datos de
cartera de cada una.

## Requirements

### Requirement: Líneas contables de CLIENTES CONTADO
`PROC_LIST_INTEG_CLI_CONTADO(P_FECHA_DESDE, P_FECHA_HASTA)` SHALL devolver las líneas que
`PROC_LIST_CONTROL_MOV_CONTABLE` lista para la cuenta con `CUENTAS.CODIGO_JERARQUICO = '1.1.06.004.001'` en el
período (comprobantes de módulos y movimientos de fondos), con `FECHA`, `TIPO_COMPROBANTE`, `NOMBRE_CLIENTE`,
`NUM_COMPROBANTE`, `CONCEPTO`, `MOVTO_DEBE`, `MOVTO_HABER`, `LEYENDA`, `ALIAS` y `NRO_COMPROBANTE_ASOCIADO`
tomados de esa línea.

#### Scenario: Totales iguales al Informe Control Contable Módulos
- **WHEN** se ejecuta `PROC_LIST_INTEG_CLI_CONTADO` para un período
- **THEN** la suma de `MOVTO_DEBE` y la suma de `MOVTO_HABER` son iguales a las de `PROC_LIST_CONTROL_MOV_CONTABLE` para el mismo período filtrado por la cuenta 4104

#### Scenario: Otras cuentas no se listan
- **WHEN** un movimiento del período afecta solo cuentas distintas de 1.1.06.004.001
- **THEN** no aparece en el resultado

### Requirement: Columnas en el orden del modelo
El resultado SHALL exponer, en este orden, `FECHA`, `TIPO_COMPROBANTE`, `NOMBRE_CLIENTE`, `NUM_COMPROBANTE`,
`CONCEPTO`, `SALDO_ANTERIOR`, `MOVTO_DEBE`, `MOVTO_HABER`, `SALDO_FINAL`, `LEYENDA`, `ALIAS`,
`NRO_COMPROBANTE_ASOCIADO`, `COD_ASIENTO`, `PROPUESTA`, `TIPO_CONTRATO`, `DESCRIPCION`, `PLAN_MODELO`,
`TIPO_PROPUESTA`, `NRO_COMPROBANTE_FAC`, `MODALIDAD_COBRO`, `CONDICION_VENTA`, `SUCURSAL` y `ESTADO`, seguidas
de `COD_CREDITO`, `COD_MOVIMIENTO_FONDO`, `RESULTADO` y `MENSAJE_ERROR`.

#### Scenario: Excel exportado con las columnas del modelo
- **WHEN** se exporta el panel "Integración Saldo Clientes Contado" desde `abm/exportador_excel`
- **THEN** el Excel trae esas columnas en ese orden

### Requirement: Una fila por crédito imputado
Cuando una línea de fondos imputa cuotas (`CUOTAS.COD_MOVIMIENTO_FONDO` o `CUOTAS.COD_MOVIMIENTO_TRAS_ANT` igual
al movimiento) de más de un crédito, el listado SHALL devolver una fila por crédito. El debe o haber de cada fila
es proporcional a la suma de `CUOTAS.TOTAL` imputada a ese crédito, y las filas de la línea suman exactamente su
importe original (la diferencia de redondeo va a la última fila).

#### Scenario: Cobro que paga dos créditos
- **WHEN** un cobro de 1.000 en la cuenta imputa 600 a cuotas del crédito A y 400 a cuotas del crédito B
- **THEN** el listado devuelve dos filas para ese cobro, con `MOVTO_HABER` 600 (`COD_CREDITO` A) y 400 (`COD_CREDITO` B)

#### Scenario: Cobro de un solo crédito
- **WHEN** el cobro A-L002-00055855 (movimiento 622644, 3.000) imputa solo cuotas del crédito 145775
- **THEN** el listado devuelve una sola fila con `MOVTO_HABER` 3.000 y `COD_CREDITO` 145775

### Requirement: Saldo anterior y final del crédito
`SALDO_ANTERIOR` SHALL ser el saldo del crédito antes del movimiento y `SALDO_FINAL` SHALL ser
`SALDO_ANTERIOR + MOVTO_DEBE - MOVTO_HABER`. En un cobro, el saldo anterior es el mayor
`CUOTAS.SALDO_ANTERIOR` de las cuotas que el movimiento imputa a ese crédito. Las filas sin crédito tienen
`SALDO_ANTERIOR` y `SALDO_FINAL` nulos.

#### Scenario: Saldo del cobro de ejemplo del cliente
- **WHEN** se lista el 02/06/2026 en tepic-prod
- **THEN** la fila de A-L002-00055855 tiene `SALDO_ANTERIOR` 72.101,94, `MOVTO_HABER` 3.000 y `SALDO_FINAL` 69.101,94

#### Scenario: Factura que origina el crédito
- **WHEN** la línea es la factura de origen de un crédito (`CREDITOS.COD_TALONARIO_FACTURA` / `NUMERO_FACTURA`)
- **THEN** `SALDO_ANTERIOR` es 0

#### Scenario: Nota de crédito sobre un crédito
- **WHEN** se lista el 01/06/2026 en tepic-prod
- **THEN** la fila de N-0001-00002985 tiene `COD_CREDITO` 137752 (el crédito de las cuotas que la NC factura),
  `SALDO_ANTERIOR` 54.422,04 (`MAX(CUOTAS.SALDO_ANTERIOR)` de esas cuotas), `MOVTO_HABER` 54.421,68 y
  `SALDO_FINAL` 0,36 (resto de redondeo del crédito; el Excel modelo muestra 54.421,68 / 0)

### Requirement: Datos de cartera desde el crédito
Las filas con crédito SHALL tomar los datos de cartera del crédito: `PROPUESTA` (`PROPUESTA.LEGAJO`),
`TIPO_CONTRATO`, `DESCRIPCION` (`CREDITOS.DESCRIPCION`), `PLAN_MODELO` (`PLANES_VENTAS_MODELOS.NOMBRE` del
contrato), `TIPO_PROPUESTA`, `NRO_COMPROBANTE_FAC` (`CREDITOS.NUMERO_FACTURA`), `MODALIDAD_COBRO`,
`CONDICION_VENTA`, `SUCURSAL` y `ESTADO` (`ESTADOS_DEUDAS.ESTADO` actual del crédito), con el mismo criterio que
el reporte de cartera `CONSULTA_DEUDA_CREDITOS_HIST4`.

#### Scenario: Cartera del cobro de ejemplo
- **WHEN** se lista el 02/06/2026 en tepic-prod
- **THEN** la fila de A-L002-00055855 tiene `PROPUESTA` 132579 y `NRO_COMPROBANTE_FAC` F-0001-90002000

#### Scenario: Estado actual, no histórico
- **WHEN** el estado de deuda de un crédito cambia después del período listado
- **THEN** `ESTADO` muestra el estado actual

### Requirement: Datos de cartera de líneas sin crédito
Las filas sin crédito SHALL tomar los datos de cartera de la misma factura: un cobro de contado, de la factura
con `COMPROBANTES.COD_MOVIMIENTO_FONDO` igual al movimiento; una nota de crédito sin crédito, de su factura
asociada. `PROPUESTA`, `TIPO_CONTRATO`, `DESCRIPCION`, `PLAN_MODELO` y `TIPO_PROPUESTA` salen del contrato de
esa factura; `MODALIDAD_COBRO` y `ESTADO` quedan nulos.

#### Scenario: Venta de contado con contrato
- **WHEN** un cobro de contado está vinculado a una factura que tiene contrato
- **THEN** la fila trae `NRO_COMPROBANTE_FAC` de esa factura y `PROPUESTA` del contrato, sin `COD_CREDITO`

#### Scenario: Factura sin contrato
- **WHEN** la factura vinculada no tiene contrato
- **THEN** la fila trae `NRO_COMPROBANTE_FAC`, `CONDICION_VENTA` y `SUCURSAL`, y las columnas del contrato vacías

#### Scenario: Anticipo sin factura
- **WHEN** un movimiento de la cuenta no imputa cuotas ni está vinculado a ninguna factura
- **THEN** la fila conserva sus datos contables y las columnas de cartera vacías

### Requirement: Asiento contable de la línea
`COD_ASIENTO` SHALL ser el asiento contable general de la línea (`ASIENTOS.COD_ASIENTO`): en los comprobantes de
módulos, `ASIENTOS_MODULOS.COD_ASIENTO_CONTABLE`; en los movimientos de fondos,
`MOVIMIENTOS_FONDOS.COD_ASIENTO_CONTABLE`.

#### Scenario: Asiento del cobro de ejemplo
- **WHEN** se lista el 02/06/2026 en tepic-prod
- **THEN** la fila de A-L002-00055855 tiene `COD_ASIENTO` 669844

### Requirement: Validación de parámetros
`PROC_LIST_INTEG_CLI_CONTADO` SHALL devolver una única fila con `RESULTADO = 0` y el motivo en `MENSAJE_ERROR`
cuando falta alguna fecha, cuando `P_FECHA_DESDE` es posterior a `P_FECHA_HASTA` o cuando no existe la cuenta
1.1.06.004.001. En las filas de datos, `RESULTADO = 1`.

#### Scenario: Rango invertido
- **WHEN** se ejecuta `PROC_LIST_INTEG_CLI_CONTADO('2026-06-30', '2026-06-01')`
- **THEN** devuelve una fila con `RESULTADO = 0` y un mensaje de rango inválido

### Requirement: Panel del exportador
El exportador Excel SHALL ofrecer el panel "Integración Saldo Clientes Contado", que invoca el webservice
`PROC_LIST_INTEG_CLI_CONTADO` con los parámetros Desde (`P_FECHA_DESDE`) y Hasta (`P_FECHA_HASTA`).

#### Scenario: Exportación desde el panel
- **WHEN** en `abm/exportador_excel` se elige el panel en `cbPaneles`, se presiona `btnConstruir`, se cargan Desde y Hasta y se presiona `btnExportar`
- **THEN** se descarga un Excel con el resultado de `PROC_LIST_INTEG_CLI_CONTADO` para ese período
