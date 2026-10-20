# visualizacion-comprobante-pdf Specification

## Purpose

Define cómo se visualiza el comprobante (PDF) de una factura desde la grilla de últimas facturas
del formulario `mostrardatosfactura`, incluyendo el mecanismo de apertura en el navegador.

## Requirements

### Requirement: Apertura del comprobante en pestaña nueva
El sistema SHALL abrir el comprobante PDF asociado a una fila de `GRILLA_FACTURAS` en una pestaña
nueva del navegador al hacer click en el botón de la columna `LINK`, en lugar de mostrarlo en el
modal embebido `#modalPdf`.

#### Scenario: Click en el botón de comprobante de una factura
- **WHEN** el usuario hace click en el botón de la columna `LINK` de una fila de `GRILLA_FACTURAS`
  (handler `obtenerReporte(i)`)
- **THEN** el sistema obtiene la URL del comprobante vía `PROC_GET_FORMATO_COMPROBANTE`
  (`WebserviceJKMT.Ejecutar`) y `WebapiJKMT.llamada` a `stimulsoft/getreportpdf`, y la abre en una
  pestaña nueva del navegador en lugar de en `#modalPdf`

### Requirement: Apertura de pestaña no bloqueada por el navegador
El sistema SHALL abrir la pestaña nueva de forma síncrona en el momento del click del usuario,
asignándole la URL del comprobante recién cuando esta está disponible, para evitar que el navegador
bloquee la apertura por no originarse en un gesto directo del usuario.

#### Scenario: La URL del comprobante llega de forma asíncrona
- **WHEN** el usuario hace click en el botón de la columna `LINK`
- **THEN** el sistema abre una pestaña en blanco (`window.open('', '_blank')`) en el mismo evento
  síncrono de click, dentro de `obtenerReporte(i)`
- **AND** una vez que `mostrarPDF(params)` recibe la URL del comprobante en el callback `completado`
  de `WebapiJKMT.llamada`, asigna esa URL como `location` de la pestaña ya abierta

### Requirement: Error al obtener el comprobante
El sistema SHALL informar al usuario mediante `BSAlert()` si `PROC_GET_FORMATO_COMPROBANTE` devuelve
error, sin abrir ninguna pestaña.

#### Scenario: El stored procedure devuelve RESULTADO "0"
- **WHEN** `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO == "0"`
- **THEN** el sistema muestra `MENSAJE_ERROR` con `BSAlert()` y no abre ninguna pestaña
