# observaciones-destino-final-listado-dia Specification

## Purpose

Muestra en el listado de salidas del día del dashboard TV (`#salidasFunTV`) las observaciones de
destino final de cada servicio, cuando existen, para que el operador vea instrucciones puntuales sin
tener que abrir el registro del servicio.

## Requirements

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

### Requirement: La fila de observaciones no interfiere con el resto del listado
La fila adicional de observaciones SHALL ser puramente informativa: no participa del resaltado de
salidas próximas a partir (que sigue aplicando solo a la fila principal de tipo Cierre) y el layout
responsive del listado (horizontal y vertical) SHALL seguir mostrando sin recortes ni superposición
las 5 columnas de la fila principal con la fila de observaciones incluida debajo.

#### Scenario: Resaltado de próxima a partir con fila de observaciones presente
- **WHEN** una fila de tipo Cierre está a 30 minutos o menos de su `HORA_SALIDA` y además tiene
  `OBSERVACIONES_DEST_FINAL` cargado
- **THEN** el resaltado de parpadeo se aplica solo a la fila principal, no a la fila de
  observaciones agregada debajo

#### Scenario: Viewport vertical con fila de observaciones presente
- **WHEN** `#salidasFunTV` se renderiza en un viewport angosto/vertical y al menos un servicio
  listado tiene fila de observaciones
- **THEN** tanto las 5 columnas de la fila principal como la fila de observaciones se ven completas,
  sin recortes ni superposición con las filas de otros servicios
