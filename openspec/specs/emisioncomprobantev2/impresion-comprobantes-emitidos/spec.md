# impresion-comprobantes-emitidos Specification

## Purpose

Define qué comprobantes muestra Emisión de Comprobante V2 (`abm/emisioncomprobantev2`) al terminar una
emisión (la factura y, en contado, el Recibo de Caja) y cómo los entrega según el destino de impresión
de cada talonario.

## Requirements

### Requirement: Al emitir de contado se muestran la factura y el Recibo de Caja
Al terminar una emisión con cobro de contado (movimiento de fondos grabado desde el modal
`MODAL_MOV_FONDOS` o con modelo de movimiento de fondos, vía `continuarMovimientoFondoInterno`),
`mostrarReporteComprobante` SHALL pedir a `PROC_GET_FORMATO_COMPROBANTE` el formato de la factura
(`COD_TALONARIO`, `NRO_COMPROBANTE`) y el del Recibo de Caja (`COD_MOVIMIENTO_FONDO`), y entregar
ambos, cada uno según su propio talonario, antes del mensaje "El proceso fue realizado con éxito".

#### Scenario: Factura de contado con talonarios en Pantalla
- **WHEN** se emite una factura con condición de venta de contado, se graba el Recibo de Caja y los talonarios de la factura y del recibo tienen `DESTINO_IMPRESION` `Pantalla` (o vacío)
- **THEN** se abre el reporte de la factura y también el del Recibo de Caja, y luego aparece "El proceso fue realizado con éxito"

#### Scenario: Factura de contado con modelo de movimiento de fondos
- **WHEN** el cobro de contado se graba con modelo de movimiento de fondos (`continuarMovimientoFondoInterno(codMovFondo)`, sin pasar por `MODAL_MOV_FONDOS`)
- **THEN** `mostrarReporteComprobante` recibe el `COD_MOVIMIENTO_FONDO` grabado y entrega también el Recibo de Caja

#### Scenario: Emisión sin cobro de contado
- **WHEN** se emite una factura en cuenta corriente o sin movimiento de fondos
- **THEN** solo se entrega la factura, como hoy

#### Scenario: Recibo sin formato de impresión
- **WHEN** `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO = 0` para el `COD_MOVIMIENTO_FONDO`
- **THEN** se entrega la factura y el mensaje de éxito agrega el `MENSAJE_ERROR` devuelto para el recibo

### Requirement: Cada comprobante se entrega según MOSTRAR y DESTINO_IMPRESION
Para la factura y para el Recibo de Caja, Emisión de Comprobante V2 SHALL leer `MOSTRAR` y
`DESTINO_IMPRESION` de `PROC_GET_FORMATO_COMPROBANTE`: si `MOSTRAR = 0` no lo entrega y no avisa; si
`MOSTRAR = 1`, con `Pantalla` abre el reporte con `ReporteJKMT.stimulsoft`, con `Impresora` lo imprime
desde el PDF generado en el servidor, y con `Archivo` genera el PDF y lo abre en una ventana nueva.

#### Scenario: Talonario de impresora fiscal
- **WHEN** la factura emitida pertenece a un talonario con `DESTINO_IMPRESION = 'Impresora Fiscal(Epson)'` (`MOSTRAR = 0`)
- **THEN** no se abre ni se imprime ningún reporte de la factura, no se muestra aviso, y aparece "El proceso fue realizado con éxito"

#### Scenario: Recibo de talonario fiscal y factura en Pantalla
- **WHEN** en una emisión de contado la factura tiene `MOSTRAR = 1` con destino `Pantalla` y el recibo `MOSTRAR = 0`
- **THEN** solo se abre la factura, sin aviso sobre el recibo

#### Scenario: Talonario con destino Impresora
- **WHEN** el comprobante tiene `MOSTRAR = 1` y `DESTINO_IMPRESION = 'Impresora'`
- **THEN** se genera el PDF en el servidor (`stimulsoft/getreportpdf`) y se abre el diálogo de impresión del navegador, sin abrir el reporte en pantalla

#### Scenario: Talonario con destino Archivo
- **WHEN** el comprobante tiene `MOSTRAR = 1` y `DESTINO_IMPRESION = 'Archivo'`
- **THEN** se genera el PDF en el servidor y se abre en una ventana nueva

### Requirement: Fin del proceso después de entregar los comprobantes
Después de entregar los comprobantes que correspondan, Emisión de Comprobante V2 SHALL mostrar
"El proceso fue realizado con éxito" y, al cerrarlo, ejecutar `finalizarPantallaComprobante` (volver
a `urlRetorno` o recargar), como hoy.

#### Scenario: Cierre del mensaje de éxito
- **WHEN** el usuario cierra el mensaje "El proceso fue realizado con éxito"
- **THEN** la pantalla vuelve al formulario de origen si se abrió con `cod_servicio` por URL, o se recarga en los demás casos
