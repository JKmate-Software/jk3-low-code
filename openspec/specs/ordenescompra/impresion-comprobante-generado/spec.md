# impresion-comprobante-generado Specification

## Purpose

Cubre la apertura del reporte del comprobante de proveedor al terminar de grabar una orden de compra
o una nota de pedido en el formulario `ordenescompra` (1002011537), y el retorno del operador al
listado `circuitosposibles` una vez que el visor quedó abierto.

## Requirements

### Requirement: El reporte del comprobante se abre antes de abandonar el formulario

Al confirmar el grabado desde `continuarGuardarOrdenCompra` o desde `imprimirComprobante`
(`eventos/1002011537-FORM_SCRIPTS.js`), el formulario SHALL abrir el visor del reporte que devuelve
`PROC_GET_FORMATO_COMPROBANTE` (campo `REPORTE_JK3`, parámetros `JSON_PARAMETROS`) y MUST completar
esa apertura antes de navegar a `/abm/circuitosposibles`.

La navegación a `/abm/circuitosposibles` MUST estar encadenada al resultado de
`ReporteJKMT.stimulsoft(...)`, nunca ejecutarse de forma independiente en el mismo turno de
ejecución.

#### Scenario: Grabado exitoso de una orden de compra

- **WHEN** el operador termina de grabar en `ordenescompra` y responde "No" al `BSConfirm` de
  adjuntar archivos, disparando `continuarGuardarOrdenCompra`
- **THEN** `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO = 1` con su `REPORTE_JK3`
- **AND** se abre el visor de ese reporte en una pestaña nueva
- **AND** recién después el navegador va a
  `/abm/circuitosposibles?VCODPERFIL=<perfil>&VDESPERFIL=<descripción del perfil>`

#### Scenario: Impresión de una nota de pedido ya generada

- **WHEN** se invoca `imprimirComprobante` con el `COD_COMPROBANTE_PROVEEDOR` de la nota de pedido
  recién generada
- **THEN** se abre el visor del reporte correspondiente a ese comprobante
- **AND** recién después el navegador va a `/abm/circuitosposibles` con `VCODPERFIL` y `VDESPERFIL`

### Requirement: El operador vuelve a circuitosposibles aunque el reporte falle

Si la apertura del reporte falla, el formulario SHALL informar el problema y MUST igualmente navegar
a `/abm/circuitosposibles` con los mismos parámetros `VCODPERFIL` y `VDESPERFIL`, en vez de dejar al
operador en un formulario ya grabado y sin salida.

#### Scenario: El comprobante no tiene reporte configurado

- **WHEN** `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO = 0` con su `MENSAJE_ERROR`
- **THEN** se muestra ese mensaje al operador con `BSAlert`
- **AND** el navegador va igualmente a `/abm/circuitosposibles` con `VCODPERFIL` y `VDESPERFIL`

#### Scenario: La apertura del visor termina en error

- **WHEN** `ReporteJKMT.stimulsoft(...)` rechaza su promesa (por ejemplo, porque
  `getreportexnombre` falla)
- **THEN** el navegador va igualmente a `/abm/circuitosposibles` con `VCODPERFIL` y `VDESPERFIL`
- **AND** el formulario no queda bloqueado esperando una navegación que nunca ocurre
