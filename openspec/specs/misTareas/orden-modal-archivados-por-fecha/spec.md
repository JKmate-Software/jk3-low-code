# orden-modal-archivados-por-fecha Specification

## Purpose

Define cómo se ordena la grilla `GRID_ARCHIVADOS` del modal de Archivados de `170421183-misTareas`
por fecha de creación, controlado por el select "Mas recientes/Mas antiguos", resuelto siempre en
SQL.

## Requirements

### Requirement: Ordenamiento por fecha de creación resuelto en SQL

`GET_ASIGNACION_DESARROLLADORES` SHALL ordenar las filas con `ESTADO_ASIGNACION = 'ARCHIVADO'`
exclusivamente por `FECHA_HORA_CREA` (según `IN_ORDEN_DESC`), ignorando cualquier valor residual de
`ORDEN_KANBAN`, `FECHA_COMPROMISO` o `PRIORIDAD` que la tarea haya conservado de cuando estaba
activa en el tablero Kanban. Las filas con otro `ESTADO_ASIGNACION` SHALL seguir ordenándose
exactamente igual que hoy (`ORDEN_KANBAN`, `FECHA_COMPROMISO`, `PRIORIDAD` antes que
`FECHA_HORA_CREA`), sin cambios.

#### Scenario: Tarea archivada con ORDEN_KANBAN/FECHA_COMPROMISO residuales se ordena por fecha de creación
- **WHEN** `GET_ASIGNACION_DESARROLLADORES` se invoca con `IN_ORDEN_DESC = 1` y existen dos filas
  con `ESTADO_ASIGNACION = 'ARCHIVADO'` donde la más antigua (por `FECHA_HORA_CREA`) tiene un
  `ORDEN_KANBAN` numéricamente menor que la más reciente
- **THEN** la fila con `FECHA_HORA_CREA` más reciente aparece antes en el resultado, sin importar
  el valor de `ORDEN_KANBAN`/`FECHA_COMPROMISO`/`PRIORIDAD` de ninguna de las dos filas

#### Scenario: El orden del Kanban no cambia
- **WHEN** `GET_ASIGNACION_DESARROLLADORES` se invoca con cualquier valor de `IN_ORDEN_DESC` para
  filas con `ESTADO_ASIGNACION <> 'ARCHIVADO'`
- **THEN** el orden resultante es idéntico al que producía el `ORDER BY` antes de este change
  (`ORDEN_KANBAN` sigue dominando sobre `FECHA_COMPROMISO`, `PRIORIDAD` y `FECHA_HORA_CREA`)

### Requirement: El select de orden dispara la recarga de la grilla

El `change` de `CONTROL_FORM_170422489` (modal de Archivados, `170421183-FORM_SCRIPTS.js`) SHALL
invocar `recargarTareas()`, de modo que el valor elegido en el select llegue como `IN_ORDEN_DESC` a
`GET_ASIGNACION_DESARROLLADORES` y `GRID_ARCHIVADOS` se repinte con el nuevo orden.

#### Scenario: Elegir "Mas antiguos" reordena la grilla
- **WHEN** el usuario tiene el modal de Archivados abierto y cambia el select
  `CONTROL_FORM_170422489` de "Mas recientes" a "Mas antiguos"
- **THEN** se dispara `recargarTareas()`, que envía `IN_ORDEN_DESC: 0` a
  `GET_ASIGNACION_DESARROLLADORES`, y `GRID_ARCHIVADOS` se repinta con las tareas archivadas
  ordenadas por `FECHA_HORA_CREA` ascendente

### Requirement: Orden por defecto al abrir el modal

Al abrir el modal de Archivados por primera vez (sin interacción previa del usuario con el select),
`GRID_ARCHIVADOS` SHALL mostrar las tareas archivadas ordenadas por `FECHA_HORA_CREA` descendente
(más reciente primero), consistente con el valor inicial (`"1"` = "Mas recientes") de
`CONTROL_FORM_170422489`.

#### Scenario: Primera apertura del modal
- **WHEN** el usuario abre el modal de Archivados sin haber tocado el select de orden
- **THEN** `GRID_ARCHIVADOS` muestra las tareas archivadas con la de `FECHA_HORA_CREA` más reciente
  primero
