## MODIFIED Requirements

### Requirement: Fila de observaciones de destino final por servicio
`PROC_GET_SALIDAS_FUN_DIA` SHALL devolver la columna `OBSERVACIONES_DEST_FINAL` de cada servicio ya
compuesta con el formato `"Coronas: xx | Utiliza minibus: Si/No | Obs: <texto>"`, en ambos branches
del `UNION ALL` (Cierre y Sin coordinación), donde:
- `xx` = `SERVICIO_SEPELIO.CANTIDAD_CORONAS` (0 si viene nulo)
- `Si/No` = `SERVICIO_SEPELIO.UTILIZA_MINIBUS` traducido a texto ("No" si viene nulo)
- `<texto>` = `SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL` original (puede quedar vacío)

`sfPintarFilas` (evento `eventos/1125813951-FORM_SCRIPTS.js`, contenedor `#sfFilas` del control
`CONTROL_FORM_11258207`) SHALL seguir agregando, debajo de la fila principal (`.sf-fila-grid.sf-fila`)
de ese servicio, una fila adicional (`sf-observaciones`) con el valor de `OBSERVACIONES_DEST_FINAL`
tal cual lo devuelve el procedure, sin recomponerlo en el cliente. La fila adicional SHALL agregarse
siempre, ya que el procedure garantiza que `OBSERVACIONES_DEST_FINAL` nunca viene vacío.

#### Scenario: Servicio con observaciones de destino final cargadas
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` devuelve un servicio con `CANTIDAD_CORONAS = 3`,
  `UTILIZA_MINIBUS = 1` y observación de texto `"Avisar al portero"`, y por lo tanto
  `OBSERVACIONES_DEST_FINAL = "Coronas: 3 | Utiliza minibus: Si | Obs: Avisar al portero"`
- **THEN** el listado muestra, debajo de la fila principal de ese servicio, una fila adicional con ese
  texto tal cual lo devolvió el procedure

#### Scenario: Servicio sin observaciones de destino final
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` devuelve un servicio sin observación de texto cargada (y
  `CANTIDAD_CORONAS`/`UTILIZA_MINIBUS` en cualquier valor, incluido nulo), por lo que
  `OBSERVACIONES_DEST_FINAL = "Coronas: 0 | Utiliza minibus: No | Obs: "` (u otra combinación con el
  segmento `Obs:` vacío)
- **THEN** el listado igual muestra la fila adicional para ese servicio, con el texto que devolvió el
  procedure

#### Scenario: Listado con servicios mixtos (con y sin observaciones)
- **WHEN** el resultado de `PROC_GET_SALIDAS_FUN_DIA` para el día consultado mezcla servicios con
  distintas combinaciones de coronas, minibus y observación de texto
- **THEN** todos los servicios muestran su fila adicional compuesta, cada uno con el texto que le
  devolvió el procedure — a diferencia del comportamiento anterior, ningún servicio queda sin fila
  adicional
