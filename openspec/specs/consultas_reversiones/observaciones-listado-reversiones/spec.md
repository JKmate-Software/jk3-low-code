# observaciones-listado-reversiones Specification

## Purpose

Mostrar en la grilla de `abm/consultas_reversiones` la observación registrada al hacer cada
reversión de fondos, para consultar el motivo sin abrir cada movimiento.

## Requirements

### Requirement: PROC_MOVIMIENTOS_REVERSION devuelve la observación
`PROC_MOVIMIENTOS_REVERSION` SHALL devolver un campo de salida `OBSERVACIONES` con el valor de
`MOVIMIENTOS_FONDOS.OBSERVACIONES` del movimiento de reversión de cada fila, sin cambiar sus
parámetros de entrada ni los campos de salida existentes.

#### Scenario: Reversión con observación
- **WHEN** se ejecuta `PROC_MOVIMIENTOS_REVERSION` sobre un rango que incluye una reversión grabada
  con observación "Cheque extraviado"
- **THEN** la fila de esa reversión trae `OBSERVACIONES = 'Cheque extraviado'`

### Requirement: La grilla muestra la columna Observaciones
La grilla `grillita` SHALL mostrar una columna visible "Observaciones" (campo `OBSERVACIONES`) a
continuación de "Sucursal". El evento `CONTROL_FORM_1117412096_CLICK` (botón `btnConsultar`) SHALL
normalizar `OBSERVACIONES` nulo a cadena vacía antes de llenar la grilla, de modo que las
reversiones sin observación (incluidas las anteriores a este cambio) se vean vacías.

#### Scenario: Consulta con reversiones con y sin observación
- **WHEN** el usuario consulta un rango con una reversión con observación "Cheque extraviado" y otra
  anterior sin observación
- **THEN** la columna "Observaciones" muestra "Cheque extraviado" en la primera y queda vacía (sin
  "null" ni "undefined") en la segunda
