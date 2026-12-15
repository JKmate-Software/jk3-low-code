## Purpose

Expone, para cada tarea devuelta por los procedures que alimentan los listados y el kanban de
`abm/misTareas`, el nombre y color de la etiqueta personal asociada, para que pueda pintarse en
esos listados y en el modal de detalle de tarea sin una consulta adicional por tarea.

## ADDED Requirements

### Requirement: Etiqueta en el resultado de GET_ACTUAL_HORARIOS_DES

El procedure `GET_ACTUAL_HORARIOS_DES` SHALL devolver, para cada tarea, el nombre y color de la
etiqueta asociada (si tiene una) en las columnas `ETIQUETA_NOMBRE VARCHAR(100)` y
`ETIQUETA_COLOR VARCHAR(20)`. Para una tarea sin etiqueta asociada, ambas columnas SHALL devolver
`NULL`. El procedure SHALL mantener sin cambios todos los parámetros de entrada y columnas de
salida ya existentes.

#### Scenario: Tarea con etiqueta asociada
- **WHEN** se invoca `GET_ACTUAL_HORARIOS_DES` y una tarea devuelta tiene una etiqueta asociada
- **THEN** la fila de esa tarea trae `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR` completos

#### Scenario: Tarea sin etiqueta asociada
- **WHEN** se invoca `GET_ACTUAL_HORARIOS_DES` y una tarea devuelta no tiene ninguna etiqueta
  asociada
- **THEN** `ETIQUETA_NOMBRE` y `ETIQUETA_COLOR` de esa fila vienen en `NULL`

### Requirement: Etiqueta en el resultado de GET_ASIGNACION_DESARROLLADORES

El procedure `GET_ASIGNACION_DESARROLLADORES` SHALL devolver las mismas columnas de etiqueta
(`ETIQUETA_NOMBRE`/`ETIQUETA_COLOR`) que `GET_ACTUAL_HORARIOS_DES`, consistentes entre sí para una
misma tarea, dado el `LEFT JOIN` existente entre ambos procedures. El procedure SHALL mantener sin
cambios todos los parámetros de entrada y columnas de salida ya existentes.

#### Scenario: Consistencia de etiqueta entre ambos procedures
- **WHEN** una misma tarea aparece en el resultado de `GET_ASIGNACION_DESARROLLADORES` (vía su
  `LEFT JOIN` contra `GET_ACTUAL_HORARIOS_DES`)
- **THEN** los valores de `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR` para esa tarea coinciden con los que
  devuelve `GET_ACTUAL_HORARIOS_DES` para la misma tarea

### Requirement: Etiqueta en el modal de detalle de tarea

El modal de detalle de tarea de `abm/misTareas` SHALL mostrar una fila "Etiqueta" con el nombre y
el badge/color correspondiente cuando la tarea tiene una etiqueta asociada, reutilizando
`ETIQUETA_NOMBRE`/`ETIQUETA_COLOR` ya disponibles en el registro de la tarea.

#### Scenario: Detalle de tarea con etiqueta asociada
- **WHEN** el usuario abre el modal de detalle de una tarea que tiene una etiqueta asociada
- **THEN** el modal muestra la fila "Etiqueta" con el nombre y el badge/color de esa etiqueta

#### Scenario: Detalle de tarea sin etiqueta asociada
- **WHEN** el usuario abre el modal de detalle de una tarea sin etiqueta asociada
- **THEN** el modal SHALL NOT mostrar la fila "Etiqueta"
