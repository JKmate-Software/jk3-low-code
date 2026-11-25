# generar_traslado_anticipo_cl/traslado-anticipo-cliente Specification

## Purpose

Define cómo el formulario `abm/generar_traslado_anticipo_cl` ofrece y genera el traslado de anticipos
de clientes, para que cada anticipo se traslade una sola vez, por su importe y quede vinculado a sus
cuotas.

## Requirements

### Requirement: El importe ofrecido no se multiplica
`PROC_GET_MOV_TRASL_CLI` MUST ofrecer, por crédito, movimiento de cobro y fecha de rendición, una sola fila de cuotas cuyo `MONTO_IMPUTADO` sea la suma de `CUOTAS.TOTAL` de las cuotas sin traslado, sin importar cuántos comprobantes vigentes tenga el crédito ni cuántos renglones pasivos tenga el cobro.

#### Scenario: Crédito con dos facturas vigentes
- **WHEN** el crédito 146092 tiene vigentes P-0000-00000137 y P-0000-00000156 y una cuota de $10.075 cobrada con A-P000-00004621
- **THEN** `PROC_GET_MOV_TRASL_CLI` devuelve una sola fila de cuotas para ese crédito con `MONTO_IMPUTADO` = 10.075

#### Scenario: Cobro con dos renglones pasivos
- **WHEN** el cobro A-H004-00032311 tiene dos renglones de `DET_MOVIMIENTOS_FONDOS` en cuenta pasiva ($32.000 y $30.000) y cancela una cuota de $62.000
- **THEN** la fila del crédito 146063 tiene `MONTO_IMPUTADO` = 62.000

### Requirement: No se ofrecen renglones sin importe
`PROC_GET_MOV_TRASL_CLI` MUST omitir los grupos de cuotas o de cuotas periódicas cuya suma de `TOTAL` sea menor o igual a cero.

#### Scenario: Pago 2 cancelado con nota de crédito
- **WHEN** al crédito 145527 solo le queda sin traslado el pago 2 de la cuota 0, con `TOTAL` = 0
- **THEN** `PROC_GET_MOV_TRASL_CLI` no devuelve fila para ese crédito y ese cobro

### Requirement: No se genera un traslado sin importe
`PROC_GEN_MOV_TRASL_ANT_CLI_JK3` MUST NOT insertar un movimiento de traslado cuando el total del grupo seleccionado sea menor o igual a cero.

#### Scenario: Grupo seleccionado en cero
- **WHEN** el lote (`FILTRO`) tiene seleccionado un grupo cuya suma de `MONTO_IMPUTADO` es 0
- **THEN** no se inserta ningún `MOVIMIENTOS_FONDOS` para ese grupo y las cuotas no cambian su `COD_MOVIMIENTO_TRAS_ANT`

### Requirement: Un anticipo ya trasladado no se vuelve a trasladar
`PROC_GEN_MOV_TRASL_ANT_CLI_JK3` MUST devolver `RESULTADO = 0` sin generar nada cuando alguna cuota o cuota periódica con `TOTAL` > 0 del lote seleccionado ya tenga `COD_MOVIMIENTO_TRAS_ANT` informado.

#### Scenario: Doble click en Procesar
- **WHEN** se presiona `BTN_PROCESAR` dos veces sobre el mismo lote y la primera llamada ya marcó las cuotas
- **THEN** la segunda llamada devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que pide actualizar la consulta, y no se crea un segundo traslado

### Requirement: Lo trasladado no supera el anticipo del cobro
`PROC_GEN_MOV_TRASL_ANT_CLI_JK3` MUST devolver `RESULTADO = 0` sin generar nada cuando, para algún cobro de origen, lo seleccionado más los traslados vigentes (no anulados ni revertidos) supere en más de $1 la suma de los renglones pasivos con `HABER` del cobro.

#### Scenario: Cobro ya trasladado por la migración
- **WHEN** el cobro A-H001-00032378 ($16.275) tiene vigente el traslado migrado T-AC00-00000519 por $16.275 y se intenta trasladar otra vez su cuota de $16.275
- **THEN** devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que nombra el cobro, y no se genera el traslado

#### Scenario: Traslado parcial dentro del límite
- **WHEN** el cobro tiene $1.575 trasladados en cuotas periódicas y se trasladan $10.075 de cuotas, con un pasivo total de $11.650
- **THEN** el traslado se genera normalmente

### Requirement: El traslado no pisa la marca de otra cuota
Al generar un traslado, `PROC_GEN_MOV_TRASL_ANT_CLI_JK3` MUST marcar con `COD_MOVIMIENTO_TRAS_ANT` solo las cuotas y cuotas periódicas del grupo que todavía no tengan esa marca.

#### Scenario: Dos traslados del mismo cobro y crédito
- **WHEN** el pago 1 de una cuota ya apunta a un traslado y se genera otro traslado para el mismo crédito, cobro y fecha
- **THEN** el pago 1 conserva su `COD_MOVIMIENTO_TRAS_ANT`
