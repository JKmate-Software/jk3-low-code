# impresion-orden-compra-generada Specification

## Purpose

Cubre la apertura del reporte de la orden de compra generada desde el modal de observaciones
(`MODAL_COMP`) del formulario `generar_orden_compra` (1002011641), tanto al aceptar como al cancelar,
y el retorno del operador al listado `circuitosposibles` una vez que el visor quedó abierto.

## Requirements

### Requirement: El reporte de la orden generada se abre antes de abandonar el formulario

Al cerrar el modal de observaciones con `BTNACEPTAR` (`eventos/1002011641-100202461-BTNACEPTAR_CLICK.js`)
o con `BTNCANCELAR` (`eventos/1002011641-100202462-BTNCANCELAR_CLICK.js`), el formulario SHALL abrir
el visor del reporte cuyo nombre devuelve `getFormatoImpresion` en `REPORTE_JK3`, con los parámetros
`COD_COMPROBANTE_PROVEEDOR_ING` y `PRJ`, y MUST completar esa apertura antes de navegar a
`/abm/circuitosposibles`.

La navegación a `/abm/circuitosposibles` MUST estar encadenada al resultado de
`ReporteJKMT.stimulsoft(...)`, nunca ejecutarse de forma independiente en el mismo turno de
ejecución.

#### Scenario: El operador acepta el modal de observaciones

- **WHEN** el operador confirma con `BTNACEPTAR` y `modificarObservacionComprobanteProveedor`
  devuelve `RESULTADO = 1`
- **AND** `getCodFormatoImpWEB3Xtalonario` devuelve un `COD_FORMATO_IMPRESION_WEB3` no vacío
- **THEN** se abre el visor del reporte que devolvió `getFormatoImpresion`
- **AND** recién después el navegador va a
  `/abm/circuitosposibles?VCODPERFIL=<perfil>&VDESPERFIL=<descripción del perfil>`

#### Scenario: El operador cancela el modal de observaciones

- **WHEN** el operador cierra con `BTNCANCELAR` y el flujo llega a `getFormatoImpresion`
- **THEN** se abre el visor del reporte que devolvió `getFormatoImpresion`
- **AND** recién después el navegador va a `/abm/circuitosposibles` con `VCODPERFIL` y `VDESPERFIL`

### Requirement: El operador vuelve a circuitosposibles aunque el reporte falle

Si la apertura del reporte falla, ambos botones SHALL navegar igualmente a `/abm/circuitosposibles`
con los mismos parámetros `VCODPERFIL` y `VDESPERFIL`, en vez de dejar al operador en un formulario
cuya orden de compra ya se generó.

#### Scenario: La apertura del visor termina en error

- **WHEN** `ReporteJKMT.stimulsoft(...)` rechaza su promesa tras confirmar con `BTNACEPTAR` o
  `BTNCANCELAR`
- **THEN** el navegador va igualmente a `/abm/circuitosposibles` con `VCODPERFIL` y `VDESPERFIL`
- **AND** el formulario no queda bloqueado esperando una navegación que nunca ocurre
