## ADDED Requirements

### Requirement: Modal de tareas de columna por debajo del detalle
Cuando `modal-tareas-columna` y `#modal-detalle-tarea` están ambos presentes/activos en el DOM del
formulario `abm/misTareas` (el usuario abrió el detalle de una tarea desde la grilla
`GRID_TAREAS_COLUMNA` de `modal-tareas-columna`), el sistema SHALL mostrar `#modal-detalle-tarea`
completo y por encima de `modal-tareas-columna` y de su backdrop, manteniendo a `modal-tareas-columna`
como el modal de nivel más bajo del conjunto.

#### Scenario: Ver el detalle de una tarea desde la grilla de una columna
- **WHEN** el usuario tiene `modal-tareas-columna` abierto y hace click en una fila de
  `GRID_TAREAS_COLUMNA`, abriendo `#modal-detalle-tarea`
- **THEN** `#modal-detalle-tarea` se muestra completo y por encima de `modal-tareas-columna`

#### Scenario: Cerrar el detalle vuelve a dejar visible la modal de columna
- **WHEN** el usuario cierra `#modal-detalle-tarea` abierto desde `modal-tareas-columna`
- **THEN** `modal-tareas-columna` queda visible normalmente, sin backdrops ni restos del modal de
  detalle superpuestos
