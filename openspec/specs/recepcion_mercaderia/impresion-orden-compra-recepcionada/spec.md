# impresion-orden-compra-recepcionada Specification

## Purpose

Cubre la apertura del reporte `ReporteNotaPedido` al generar la recepción de mercadería desde
`BTNGENERARORDENCOMPRA` en el formulario `recepcion_mercaderia` (1002011643), y el retorno del
operador al listado `circuitosposibles` una vez que el visor quedó abierto.

## Requirements

### Requirement: El reporte de la recepción se abre antes de abandonar el formulario

Al confirmar el `BSAlert` de "El proceso fue realizado con éxito" en
`eventos/1002011643-100202447-BTNGENERARORDENCOMPRA_CLICK.js`, el formulario SHALL abrir el visor de
`ReporteNotaPedido` con los parámetros `COD_COMPROBANTE_PROVEEDOR_ING` y `PRJ` (más
`COD_EMPRESA_ENTRADA` cuando corre bajo el precompilador `PRJ_AMSA`), y MUST completar esa apertura
antes de navegar a `/abm/circuitosposibles`.

La navegación a `/abm/circuitosposibles` MUST estar encadenada a la finalización de
`ReporteJKMT.stimulsoft(...)`, nunca ejecutarse de forma independiente en el mismo turno de
ejecución, y MUST ocurrir tanto si `stimulsoft` devuelve una promesa como si no devuelve nada.

#### Scenario: Recepción de mercadería generada con éxito

- **WHEN** `actualizarOrdenCompra` y `generarRecepcionMercaderia` terminan sin error y el operador
  confirma el `BSAlert` de éxito
- **THEN** se abre el visor de `ReporteNotaPedido` con `COD_COMPROBANTE_PROVEEDOR_ING` del
  comprobante recién generado
- **AND** recién después el navegador va a
  `/abm/circuitosposibles?VCODPERFIL=<perfil>&VDESPERFIL=<descripción del perfil>`

#### Scenario: Instalación con precompilador PRJ_AMSA

- **WHEN** corre bajo `PRJ_AMSA` y `getempresausuario()` devuelve una empresa
- **THEN** el visor de `ReporteNotaPedido` se abre incluyendo también el parámetro
  `COD_EMPRESA_ENTRADA`
- **AND** recién después el navegador va a `/abm/circuitosposibles` con `VCODPERFIL` y `VDESPERFIL`

#### Scenario: Librería de reportes síncrona

- **WHEN** la instancia corre una versión de `api/cReporteJKMT.js` en la que
  `ReporteJKMT.stimulsoft('ReporteNotaPedido', ...)` abre el visor y devuelve `undefined` (DESARROLLO)
- **THEN** la consola no muestra `TypeError` al confirmar el `BSAlert` de éxito
- **AND** el navegador va a `/abm/circuitosposibles` con `VCODPERFIL` y `VDESPERFIL`

### Requirement: El operador vuelve a circuitosposibles aunque el reporte falle

Si la apertura del reporte falla, `BTNGENERARORDENCOMPRA` SHALL navegar igualmente a
`/abm/circuitosposibles` con los mismos parámetros `VCODPERFIL` y `VDESPERFIL`, en vez de dejar al
operador en un formulario cuya recepción de mercadería ya se generó.

#### Scenario: La apertura del visor termina en error

- **WHEN** `ReporteJKMT.stimulsoft('ReporteNotaPedido', ...)` rechaza su promesa o lanza una excepción
- **THEN** el navegador va igualmente a `/abm/circuitosposibles` con `VCODPERFIL` y `VDESPERFIL`
- **AND** el formulario no queda bloqueado esperando una navegación que nunca ocurre
