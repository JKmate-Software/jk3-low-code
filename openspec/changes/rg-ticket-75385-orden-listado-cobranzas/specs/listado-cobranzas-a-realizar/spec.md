## Purpose

Define el orden en que el reporte web `ReporteCobranzasRealizar` ("Listado Cobranzas a Realizar")
muestra los comprobantes adeudados de cada cliente, para que el listado se pueda leer y repetir.

## ADDED Requirements

### Requirement: Orden de comprobantes dentro de cada cliente
El reporte `ReporteCobranzasRealizar` SHALL mostrar las filas del datasource `getDeudaXCliente`
(SP `PROC_DEUDA_X_CLIENTES`), dentro de cada grupo por `COD_CLIENTE`, ordenadas en forma ascendente
por `COBERTURA`, `COD_TALONARIO` y `NRO_COMPROBANTE`. Las filas sin cobertura MUST aparecer antes que
las que tienen cobertura. El orden MUST ser el mismo cada vez que se genera el listado con los mismos
datos.

#### Scenario: Cliente con comprobantes de varias coberturas
- **WHEN** se genera el listado filtrando el cliente ASOCIACION MUTUAL GENERATIVA
- **THEN** los comprobantes salen agrupados por `COBERTURA` (primero los sin cobertura, después en orden alfabético) y, dentro de cada cobertura, por `COD_TALONARIO` y `NRO_COMPROBANTE` correlativos

#### Scenario: Mismo listado generado dos veces
- **WHEN** se genera dos veces el listado con los mismos parámetros y sin cambios en los datos
- **THEN** las filas salen en el mismo orden las dos veces

### Requirement: Un bloque por cliente sin filtro de cliente
Cuando se genera sin filtro de cliente (`FILTRO_CLIENTE` = -1 o nulo), el reporte
`ReporteCobranzasRealizar` SHALL mostrar cada cliente en un único grupo (`GroupHeaderBand1` /
`GroupFooterBand1`), aunque tenga comprobantes de varias coberturas. Los grupos MUST salir en orden
ascendente de `COD_CLIENTE`.

#### Scenario: Listado de todos los clientes
- **WHEN** se genera el listado sin filtro de cliente
- **THEN** cada cliente aparece una sola vez, con un encabezado "Cliente:" y un "Total Cliente:"

### Requirement: Totales sin cambios
El orden nuevo MUST NOT cambiar los importes de "Total Cliente:" ni de "Total General:" del reporte
`ReporteCobranzasRealizar`.

#### Scenario: Totales antes y después del cambio
- **WHEN** se genera el listado de un cliente con los mismos parámetros antes y después del cambio
- **THEN** "Total Cliente:" y "Total General:" muestran los mismos importes en Total del Comprobante y Total Deuda
