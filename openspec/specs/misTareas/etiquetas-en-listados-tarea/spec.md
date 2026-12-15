# etiquetas-en-listados-tarea Specification

## Purpose

Expone, para cada tarea devuelta por los procedures que alimentan los listados y el kanban de
`abm/misTareas`, el nombre y color de la etiqueta personal asociada, para que pueda pintarse en
esos listados y en el modal de detalle de tarea sin una consulta adicional por tarea.

## Requirements

### Requirement: Etiqueta en el resultado de GET_ACTUAL_HORARIOS_DES

El procedure `GET_ACTUAL_HORARIOS_DES` SHALL devolver, para cada tarea, el nombre y color de la
PRIMERA etiqueta asociada (la de asociación más antigua, si tiene alguna) en las columnas
`ETIQUETA_NOMBRE VARCHAR(100)` y `ETIQUETA_COLOR VARCHAR(20)`, más la cantidad total de etiquetas
asociadas a esa tarea en una columna nueva `CANT_ETIQUETAS INTEGER`. Para una tarea sin ninguna
etiqueta asociada, `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR` SHALL devolver `NULL` y `CANT_ETIQUETAS`
SHALL devolver `0`. El procedure SHALL mantener sin cambios todos los parámetros de entrada y las
columnas de salida ya existentes (incluida `COD_ETIQUETAS_PERSONALES`, que pasa a identificar la
primera etiqueta en vez de "la" etiqueta de la tarea).

#### Scenario: Tarea con etiqueta asociada
- **WHEN** se invoca `GET_ACTUAL_HORARIOS_DES` y una tarea devuelta tiene al menos una etiqueta
  asociada
- **THEN** la fila de esa tarea trae `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR` de la primera etiqueta (la
  de asociación más antigua) y `CANT_ETIQUETAS` con el total de etiquetas asociadas

#### Scenario: Tarea con una sola etiqueta asociada
- **WHEN** se invoca `GET_ACTUAL_HORARIOS_DES` y una tarea devuelta tiene exactamente una etiqueta
  asociada
- **THEN** la fila de esa tarea trae `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR` de esa etiqueta y
  `CANT_ETIQUETAS = 1`

#### Scenario: Tarea con varias etiquetas asociadas
- **WHEN** se invoca `GET_ACTUAL_HORARIOS_DES` y una tarea devuelta tiene 3 etiquetas asociadas
- **THEN** la fila de esa tarea trae `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR` de la etiqueta asociada más
  antigua y `CANT_ETIQUETAS = 3`

#### Scenario: Tarea sin etiqueta asociada
- **WHEN** se invoca `GET_ACTUAL_HORARIOS_DES` y una tarea devuelta no tiene ninguna etiqueta
  asociada
- **THEN** `ETIQUETA_NOMBRE` y `ETIQUETA_COLOR` de esa fila vienen en `NULL` y `CANT_ETIQUETAS = 0`

### Requirement: Etiqueta en el resultado de GET_ASIGNACION_DESARROLLADORES

El procedure `GET_ASIGNACION_DESARROLLADORES` SHALL devolver las mismas columnas de etiqueta
(`ETIQUETA_NOMBRE`/`ETIQUETA_COLOR`/`CANT_ETIQUETAS`) que `GET_ACTUAL_HORARIOS_DES`, consistentes
entre sí para una misma tarea, dado el `LEFT JOIN` existente entre ambos procedures. El procedure
SHALL mantener sin cambios todos los parámetros de entrada y las columnas de salida ya existentes.

#### Scenario: Consistencia de etiqueta entre ambos procedures
- **WHEN** una misma tarea aparece en el resultado de `GET_ASIGNACION_DESARROLLADORES` (vía su
  `LEFT JOIN` contra `GET_ACTUAL_HORARIOS_DES`)
- **THEN** los valores de `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR`/`CANT_ETIQUETAS` para esa tarea
  coinciden con los que devuelve `GET_ACTUAL_HORARIOS_DES` para la misma tarea

### Requirement: Etiqueta en el modal de detalle de tarea

El modal de detalle de tarea de `abm/misTareas` SHALL mostrar una fila "Etiqueta" con el nombre y
el badge/color de cada una de las etiquetas asociadas a la tarea cuando tiene al menos una,
reutilizando los datos ya disponibles en el registro de la tarea (ver capability
`etiquetas-personales-usuario`, requirement "Etiqueta correcta en el modal de detalle de tarea",
que precisa el listado completo).

#### Scenario: Detalle de tarea con etiqueta asociada
- **WHEN** el usuario abre el modal de detalle de una tarea que tiene al menos una etiqueta asociada
- **THEN** el modal muestra la fila "Etiqueta" con el nombre y el badge/color de cada etiqueta
  asociada

#### Scenario: Detalle de tarea con etiquetas asociadas
- **WHEN** el usuario abre el modal de detalle de una tarea que tiene una o más etiquetas asociadas
- **THEN** el modal muestra la fila "Etiqueta" con el nombre y el badge/color de cada una

#### Scenario: Detalle de tarea sin etiqueta asociada
- **WHEN** el usuario abre el modal de detalle de una tarea sin ninguna etiqueta asociada
- **THEN** el modal SHALL NOT mostrar la fila "Etiqueta"
