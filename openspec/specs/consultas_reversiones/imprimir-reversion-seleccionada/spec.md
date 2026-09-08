# imprimir-reversion-seleccionada Specification

## Purpose

Permite imprimir el comprobante Stimulsoft de una única reversión seleccionada en la grilla de
resultados, sin tener que imprimir todo el listado consultado.

## Requirements

### Requirement: Botón "Imprimir" imprime la reversión seleccionada
El formulario `consultas_reversiones` SHALL exponer un botón "Imprimir" (distinto del botón
"Imprimir" existente que imprime todo el listado) que, con una fila seleccionada en `grillita`,
genera el reporte Stimulsoft de esa reversión puntual invocando `PROC_GET_FORMATO_COMPROBANTE`
con el `COD_MOVIMIENTO_FONDO` de la fila seleccionada.

#### Scenario: Imprimir con una fila seleccionada
- **WHEN** el usuario selecciona una fila de `grillita` y hace clic en "Imprimir seleccion"
- **THEN** se invoca `WebserviceJKMT.Ejecutar("PROC_GET_FORMATO_COMPROBANTE", { COD_MOVIMIENTO_FONDO: <valor de la fila seleccionada> })`
  y se abre el reporte Stimulsoft devuelto (`REPORTE_JK3` con `JSON_PARAMETROS`)

### Requirement: Botón "Imprimir" avisa si no hay fila seleccionada
El botón "Imprimir seleccion" SHALL avisar al usuario en vez de fallar silenciosamente cuando no
hay ninguna fila seleccionada en `grillita`.

#### Scenario: Imprimir sin selección
- **WHEN** el usuario hace clic en "Imprimir seleccion" sin haber seleccionado ninguna fila de
  `grillita`
- **THEN** se muestra un aviso al usuario y no se invoca `PROC_GET_FORMATO_COMPROBANTE`
