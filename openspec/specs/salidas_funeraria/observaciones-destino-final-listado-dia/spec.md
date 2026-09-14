# observaciones-destino-final-listado-dia Specification

## Purpose

Muestra en el listado de salidas del día del dashboard TV (`#salidasFunTV`) las observaciones de
destino final de cada servicio, cuando existen, para que el operador vea instrucciones puntuales sin
tener que abrir el registro del servicio.

## Requirements

### Requirement: Fila de observaciones de destino final por servicio
`PROC_GET_SALIDAS_FUN_DIA` SHALL devolver la columna `OBSERVACIONES_DEST_FINAL` de
`SERVICIO_SEPELIO` para cada servicio, en ambos branches del `UNION ALL` (Cierre y Sin
coordinación). Cuando ese valor viene con contenido, `sfPintarFilas` (evento
`eventos/1125813951-FORM_SCRIPTS.js`, contenedor `#sfFilas` del control `CONTROL_FORM_11258207`)
SHALL agregar, debajo de la fila principal (`.sf-fila-grid.sf-fila`) de ese servicio, una fila
adicional con ese texto en una tipografía de menor tamaño que el resto del listado.

#### Scenario: Servicio con observaciones de destino final cargadas
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` devuelve un servicio con `OBSERVACIONES_DEST_FINAL` no vacío
- **THEN** el listado muestra, debajo de la fila principal de ese servicio, una fila adicional con
  ese texto en fuente más chica que las demás columnas

#### Scenario: Servicio sin observaciones de destino final
- **WHEN** `PROC_GET_SALIDAS_FUN_DIA` devuelve un servicio con `OBSERVACIONES_DEST_FINAL` nulo o
  vacío
- **THEN** el listado no agrega ninguna fila adicional para ese servicio (no queda un renglón en
  blanco debajo de su fila principal)

#### Scenario: Listado con servicios mixtos (con y sin observaciones)
- **WHEN** el resultado de `PROC_GET_SALIDAS_FUN_DIA` para el día consultado mezcla servicios con y
  sin `OBSERVACIONES_DEST_FINAL` cargado
- **THEN** solo los servicios con contenido muestran su fila adicional de observaciones; los demás
  se ven igual que antes de este cambio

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
