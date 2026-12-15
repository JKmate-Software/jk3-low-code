## Purpose

Define qué comprobantes imprime el formulario `imputyfacturacion` al finalizar una corrida de
imputación y facturación: solo los creados en la corrida, en un orden fijo, cada uno en su propia
ventana y sin que un error de formato en uno impida imprimir los demás.

## ADDED Requirements

### Requirement: Impresión de los comprobantes creados en la corrida
Cuando `continuarMovimientoFondoGuardado()` recibe una respuesta exitosa de `PROC_PROCESAR_PAGOS_YF`
(webservice `setProcesarPagosYF`), el sistema SHALL imprimir cada comprobante creado en esa corrida,
resolviendo el reporte de cada uno con el webservice `PROC_GET_FORMATO_COMPROBANTE`:
- Factura: cuando la respuesta trae `NRO_COMPROBANTE_FAC`, identificada por el talonario de factura
  de la corrida + `NRO_COMPROBANTE_FAC`.
- Movimiento de fondos: cuando hay `COD_MOVIMIENTO_FONDO` válido (distinto de `-1`), identificado
  por `COD_MOVIMIENTO_FONDO` y con `USA_FORMATO_TICKET` según `chkTicket`, como hoy.
- Nota de crédito: cuando la respuesta trae `NRO_COMPROBANTE_NC`, identificada por el talonario de NC
  de la corrida + `NRO_COMPROBANTE_NC`.
- Nota de débito: cuando la respuesta trae `NRO_COMPROBANTE_ND`, identificada por el talonario de ND
  de la corrida + `NRO_COMPROBANTE_ND`.

El sistema SHALL NOT imprimir comprobantes que no se crearon en la corrida.

#### Scenario: Corrida que emite factura
- **WHEN** `PROC_PROCESAR_PAGOS_YF` devuelve `NRO_COMPROBANTE_FAC` no nulo y la corrida tiene movimiento de fondos
- **THEN** se imprimen la factura y el movimiento de fondos

#### Scenario: Imputación sin factura nueva
- **WHEN** `PROC_PROCESAR_PAGOS_YF` devuelve `NRO_COMPROBANTE_FAC`, `NRO_COMPROBANTE_NC` y `NRO_COMPROBANTE_ND` nulos
- **THEN** se imprime solo el movimiento de fondos, igual que antes de este cambio

#### Scenario: Imputación contra cuotas ya facturadas
- **WHEN** `PROC_PROCESAR_PAGOS_YF` devuelve `NRO_COMPROBANTE_FAC` nulo y `NRO_COMPROBANTE_FACTURACION` no nulo (factura preexistente)
- **THEN** la factura preexistente no se imprime, y sí se imprime el movimiento de fondos

#### Scenario: Corrida que emite factura y notas
- **WHEN** `PROC_PROCESAR_PAGOS_YF` devuelve `NRO_COMPROBANTE_FAC`, `NRO_COMPROBANTE_NC` y `NRO_COMPROBANTE_ND` no nulos
- **THEN** se imprimen los cuatro comprobantes: factura, movimiento de fondos, NC y ND

### Requirement: Orden de impresión
El sistema SHALL imprimir los comprobantes creados siempre en este orden, salteando los que no
existan: Factura, Movimiento de fondos, Nota de crédito, Nota de débito.

#### Scenario: Orden con los cuatro comprobantes
- **WHEN** la corrida crea factura, movimiento de fondos, NC y ND
- **THEN** los PDFs se generan y abren en el orden factura, movimiento de fondos, NC, ND

#### Scenario: Orden con comprobantes faltantes
- **WHEN** la corrida crea movimiento de fondos y ND, pero no factura ni NC
- **THEN** se abre primero el movimiento de fondos y después la ND

### Requirement: Una ventana por comprobante
El sistema SHALL abrir el PDF de cada comprobante impreso en una ventana propia, de modo que abrir un
comprobante no reemplace la ventana de otro abierto en la misma corrida.

#### Scenario: Dos comprobantes impresos
- **WHEN** la corrida imprime factura y movimiento de fondos
- **THEN** quedan dos ventanas de PDF abiertas, una con la factura y otra con el movimiento de fondos

### Requirement: Error de formato en un comprobante no corta la impresión del resto
Si `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO = 0` para un comprobante, el sistema SHALL
seguir imprimiendo los comprobantes restantes en el orden definido y SHALL mostrarle al operador el
`MENSAJE_ERROR` recibido dentro del alert final "El proceso fue realizado con éxito", para que otro
alert no lo tape. Lo que pasa al aceptar ese alert (recarga del formulario o
`CerrarModalImputacion`) SHALL mantenerse igual que hoy.

#### Scenario: Factura sin reporte configurado
- **WHEN** la corrida crea factura y movimiento de fondos, y `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO = 0` para la factura
- **THEN** el movimiento de fondos se imprime igual y el alert final de éxito incluye el `MENSAJE_ERROR` de la factura

#### Scenario: Sin errores de formato
- **WHEN** todos los comprobantes creados resuelven su reporte con `RESULTADO = 1`
- **THEN** el alert final muestra solo "El proceso fue realizado con éxito", como hoy
