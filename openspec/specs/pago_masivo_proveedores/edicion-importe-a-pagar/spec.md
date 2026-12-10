# pago_masivo_proveedores/edicion-importe-a-pagar Specification

## Purpose

Define cómo se valida el importe a pagar que el usuario edita en cada fila de la grilla del pago masivo a proveedores:
cuándo se acepta y cuándo se rechaza con un mensaje.

## Requirements

### Requirement: Fechas de vencimiento interpretadas como día/mes/año
Al editar `IMPORTE_A_PAGAR` en `GRILLAPAGOSMASIVOSPROVEEDORES` (evento BLUR de la columna, `actualizarImporteAPagar`),
el formulario SHALL interpretar `FECHA_VENCIMIENTO` con el formato en que la grilla lo muestra (`DD/MM/YYYY`). Esto
aplica a toda comparación y ordenamiento de cuotas de un mismo `COD_COMPROBANTE_PROVEEDOR`. El resultado de la
validación MUST ser el mismo sea cual sea el día del mes del vencimiento (≤ 12 o > 12).

#### Scenario: Pago parcial en la última cuota con vencimiento posterior al día 12
- **WHEN** un comprobante tiene dos cuotas seleccionadas con `FECHA_VENCIMIENTO` 25/10/2026 y 25/11/2026, y en la fila
  del 25/11/2026 se edita `IMPORTE_A_PAGAR` a un valor menor que `SALDO`
- **THEN** el importe queda como se cargó, no aparece "Solo se permite el pago parcial en el último comprobante." y
  `txtImporteSeleccionado` se recalcula con ese importe

#### Scenario: Mismo caso con vencimiento anterior al día 13
- **WHEN** un comprobante tiene dos cuotas seleccionadas con `FECHA_VENCIMIENTO` 05/10/2026 y 05/11/2026, y en la fila
  del 05/11/2026 se edita `IMPORTE_A_PAGAR` a un valor menor que `SALDO`
- **THEN** el importe se acepta igual que en el escenario anterior

#### Scenario: Pago parcial en una cuota que no es la última
- **WHEN** un comprobante tiene dos cuotas seleccionadas con `FECHA_VENCIMIENTO` 25/10/2026 y 25/11/2026, y en la fila
  del 25/10/2026 se edita `IMPORTE_A_PAGAR` a un valor menor que `SALDO`
- **THEN** aparece "Solo se permite el pago parcial en el último comprobante." y `IMPORTE_A_PAGAR` vuelve al `SALDO` de
  esa fila

#### Scenario: Cuota anterior sin seleccionar
- **WHEN** un comprobante tiene una cuota con `FECHA_VENCIMIENTO` 20/10/2026 y saldo pendiente sin seleccionar, y se
  edita `IMPORTE_A_PAGAR` de la cuota seleccionada del 20/11/2026
- **THEN** aparece "Debe pagar los comprobantes en orden, no se permite saltear cuotas." y `IMPORTE_A_PAGAR` de esa
  fila queda vacío

### Requirement: Importe a pagar tratado como número
El formulario SHALL conservar `IMPORTE_A_PAGAR` de cada fila de `GRILLAPAGOSMASIVOSPROVEEDORES` como valor numérico en
los datos de la grilla. Las comparaciones contra `SALDO`, el total de `txtImporteSeleccionado` y lo que
`GuardarGrillaPagosMasivos` envía al guardar MUST usar el importe completo, sin perder los separadores de miles ni los
decimales.

#### Scenario: Importe con miles en la última cuota
- **WHEN** en la única cuota seleccionada de un comprobante con `SALDO` 2.000.000,00 se edita `IMPORTE_A_PAGAR` a
  1.250.000,00
- **THEN** el importe se acepta sin mensajes, `txtImporteSeleccionado` suma 1.250.000,00 y al procesar se guarda
  1.250.000,00 en `SEMI_PAGOS_MASIVOS.IMPORTE_A_PAGAR`

#### Scenario: Reedición de una fila ya editada
- **WHEN** después de cargar 1.250.000,00 en una fila se vuelve a salir de la celda sin cambiar el valor
- **THEN** no aparece ningún mensaje y el importe sigue siendo 1.250.000,00

### Requirement: Reglas de importe vigentes
Al editar `IMPORTE_A_PAGAR` de una fila seleccionada, el formulario SHALL seguir rechazando:
- un importe mayor que `SALDO`: muestra "No puede pagar un monto superior al total." y lo lleva al saldo;
- el salteo de cuotas anteriores de un mismo `COD_COMPROBANTE_PROVEEDOR` con saldo pendiente;
- el pago parcial en una cuota que no sea la de vencimiento más tardío de ese comprobante.

Un comprobante con una sola cuota MUST admitir pago parcial.

#### Scenario: Importe mayor que el saldo
- **WHEN** en una fila seleccionada con `SALDO` 500.000,00 se edita `IMPORTE_A_PAGAR` a 600.000,00
- **THEN** aparece "No puede pagar un monto superior al total." y `IMPORTE_A_PAGAR` queda en 500.000,00

#### Scenario: Comprobante de una sola cuota
- **WHEN** un comprobante tiene una única cuota seleccionada y se edita `IMPORTE_A_PAGAR` a un valor menor que `SALDO`
- **THEN** el importe se acepta sin mensajes
