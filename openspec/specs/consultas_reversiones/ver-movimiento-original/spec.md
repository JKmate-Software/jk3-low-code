# ver-movimiento-original Specification

## Purpose

Permite imprimir el comprobante Stimulsoft del movimiento de fondos original que fue revertido por
una reversión seleccionada en la grilla de resultados, sin tener que buscarlo manualmente en otro
formulario.

## Requirements

### Requirement: Botón "Ver movimiento original" imprime el comprobante original revertido
El formulario `consultas_reversiones` SHALL exponer un botón "Ver movimiento original" que, con una
fila seleccionada en `grillita`, genera el reporte Stimulsoft del movimiento original que fue
revertido por esa reversión, invocando `PROC_GET_FORMATO_COMPROBANTE` con el
`COD_MOVIMIENTO_FONDO_ORIGINAL` de la fila seleccionada (mismo mecanismo que el botón "Imprimir
seleccion", cambiando qué movimiento se imprime).

#### Scenario: Ver movimiento original con una fila seleccionada
- **WHEN** el usuario selecciona una fila de `grillita` y hace clic en "Ver movimiento original"
- **THEN** se invoca `WebserviceJKMT.Ejecutar("PROC_GET_FORMATO_COMPROBANTE", { COD_MOVIMIENTO_FONDO: <COD_MOVIMIENTO_FONDO_ORIGINAL de la fila seleccionada> })`
  y se abre el reporte Stimulsoft devuelto (`REPORTE_JK3` con `JSON_PARAMETROS`)

### Requirement: Botón "Ver movimiento original" avisa si no hay fila seleccionada
El botón "Ver movimiento original" SHALL avisar al usuario en vez de fallar silenciosamente cuando
no hay ninguna fila seleccionada en `grillita`.

#### Scenario: Ver movimiento original sin selección
- **WHEN** el usuario hace clic en "Ver movimiento original" sin haber seleccionado ninguna fila de
  `grillita`
- **THEN** se muestra un aviso al usuario y no se invoca `PROC_GET_FORMATO_COMPROBANTE`
