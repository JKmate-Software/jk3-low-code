## MODIFIED Requirements

### Requirement: Orden agrupado por categoría de salida
El resultado de `PROC_GET_SALIDAS_FUN_DIA`, consumido por `sfCargarSalidas`/`sfPintarFilas` en
`eventos/1125813951-FORM_SCRIPTS.js` y pintado en el contenedor `#sfFilas` del control
`CONTROL_FORM_11258207`, SHALL listar primero todas las filas con `TIPO_SALIDA = 'Destino Final'`
y a continuación todas las filas con `TIPO_SALIDA = 'Instalacion'`. Dentro de cada grupo, las filas
SHALL mantener el orden ascendente por `HORA_SALIDA` que ya tienen hoy.

#### Scenario: Salidas de ambos tipos programadas para el mismo día
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` se ejecuta para una fecha con salidas de tipo Destino Final e
  Instalación mezcladas en distintos horarios
- **THEN** el resultado devuelve primero todas las filas de tipo Destino Final ordenadas por
  `HORA_SALIDA` ascendente, y luego todas las filas de tipo Instalación también ordenadas por
  `HORA_SALIDA` ascendente

#### Scenario: Solo un tipo de salida programado
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` se ejecuta para una fecha con salidas de un solo
  `TIPO_SALIDA`
- **THEN** el resultado mantiene el orden ascendente por `HORA_SALIDA` dentro de ese único grupo,
  igual que el comportamiento actual
