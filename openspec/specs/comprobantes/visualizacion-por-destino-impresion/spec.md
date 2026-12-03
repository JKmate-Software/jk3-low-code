# visualizacion-por-destino-impresion Specification

## Purpose

Regla común, réplica de `CompImpresorComprobantes.pas` del sistema de escritorio, que indica si un
comprobante se muestra al emitirlo según el destino de impresión de su talonario. La expone
`PROC_GET_FORMATO_COMPROBANTE` para todos los formularios web.

## Requirements

### Requirement: PROC_GET_FORMATO_COMPROBANTE informa si el comprobante se muestra al emitirlo
`PROC_GET_FORMATO_COMPROBANTE` SHALL devolver una columna de salida `MOSTRAR` (`SMALLINT`) que vale 1
cuando `TALONARIOS.DESTINO_IMPRESION` del talonario del comprobante es `Pantalla`, `Impresora`,
`Archivo` o NULL, y 0 en cualquier otro valor (por ejemplo `Impresora Fiscal(Epson)` o
`Impresora Fiscal(Hasar)`). El talonario es el del comprobante pedido: el de `COD_MOVIMIENTO_FONDO`
cuando se pide un movimiento de fondos, o `COD_TALONARIO` en los demás casos. El destino SHALL leerse
del talonario aunque no tenga formato de impresión web configurado.

#### Scenario: Talonario con destino Pantalla
- **WHEN** se llama a `PROC_GET_FORMATO_COMPROBANTE` con `COD_TALONARIO`/`NRO_COMPROBANTE` de un comprobante cuyo talonario tiene `DESTINO_IMPRESION = 'Pantalla'`
- **THEN** devuelve `MOSTRAR = 1`

#### Scenario: Talonario con destino Impresora o Archivo
- **WHEN** el talonario del comprobante tiene `DESTINO_IMPRESION = 'Impresora'` o `'Archivo'`
- **THEN** devuelve `MOSTRAR = 1`

#### Scenario: Talonario sin destino cargado
- **WHEN** el talonario del comprobante tiene `DESTINO_IMPRESION` NULL
- **THEN** devuelve `MOSTRAR = 1` y `DESTINO_IMPRESION = 'Pantalla'`, como hasta ahora

#### Scenario: Talonario de impresora fiscal
- **WHEN** el talonario del comprobante tiene `DESTINO_IMPRESION = 'Impresora Fiscal(Epson)'` o `'Impresora Fiscal(Hasar)'`
- **THEN** devuelve `MOSTRAR = 0`

#### Scenario: Talonario de impresora fiscal sin formato web
- **WHEN** el talonario tiene destino de impresora fiscal y no tiene formato con `REPORTE_JK3` (el SP usa el reporte por defecto del tipo de comprobante)
- **THEN** devuelve `MOSTRAR = 0`

#### Scenario: Recibo de caja pedido por movimiento de fondos
- **WHEN** se llama a `PROC_GET_FORMATO_COMPROBANTE` solo con `COD_MOVIMIENTO_FONDO`
- **THEN** `MOSTRAR` se calcula con el `DESTINO_IMPRESION` del talonario de ese movimiento (`MOVIMIENTOS_FONDOS.COD_TALONARIO`)

### Requirement: Las demás salidas de PROC_GET_FORMATO_COMPROBANTE no cambian
Agregar `MOSTRAR` SHALL NOT cambiar la firma de entrada ni los valores de `REPORTE_JK3`,
`JSON_PARAMETROS`, `DESTINO_IMPRESION`, `RESULTADO` y `MENSAJE_ERROR` para ninguna combinación de
parámetros.

#### Scenario: Consumidor existente que no lee MOSTRAR
- **WHEN** un formulario de consulta (por ejemplo `abm/ver_comprobantes`, botón `btnVerReporte`, o `abm/ver_movimientos_fondos`, botón `imprimir`) llama a `PROC_GET_FORMATO_COMPROBANTE` con los mismos parámetros que antes del cambio
- **THEN** recibe los mismos `REPORTE_JK3`, `JSON_PARAMETROS`, `DESTINO_IMPRESION`, `RESULTADO` y `MENSAJE_ERROR` que antes, más la columna `MOSTRAR`, y sigue mostrando el comprobante

#### Scenario: Comprobante sin reporte configurado
- **WHEN** no se encuentra reporte para el comprobante
- **THEN** devuelve `RESULTADO = 0` con el mismo `MENSAJE_ERROR` que antes ("El comprobante no tiene configurado un reporte de impresión")

### Requirement: La regla aplica solo al emitir
`MOSTRAR` SHALL usarse únicamente en los flujos de emisión o grabación de comprobantes. La consulta o
reimpresión de un comprobante existente (Ver Comprobantes, Ver Movimientos de Fondos y los botones
"ver comprobante" de otros formularios) SHALL mostrar el comprobante sin tener en cuenta `MOSTRAR`.

#### Scenario: Reimpresión de una factura de talonario fiscal
- **WHEN** desde `abm/ver_comprobantes` se pide ver una factura cuyo talonario es de impresora fiscal
- **THEN** el comprobante se muestra igual que antes del cambio
