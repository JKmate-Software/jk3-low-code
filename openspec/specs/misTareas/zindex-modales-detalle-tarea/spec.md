# zindex-modales-detalle-tarea Specification

## Purpose

Garantiza que, en el formulario `abm/misTareas`, ningún modal abierto desde dentro de
`#modal-detalle-tarea` quede tapado detrás de él — cada uno debe mostrarse completo y por encima,
igual que ya ocurre con `#modal-agregar-tarea`.

## Requirements

### Requirement: Modal de ver adjunto por encima del detalle
Cuando `#modal-adjunto-tarea` y `#modal-detalle-tarea` están ambos presentes/activos en el DOM del
formulario `abm/misTareas`, el sistema SHALL mostrar `#modal-adjunto-tarea` completo y por encima de
`#modal-detalle-tarea` y de su backdrop.

#### Scenario: Ver un adjunto del ticket desde el detalle de la tarea
- **WHEN** el usuario tiene `#modal-detalle-tarea` abierto y hace clic en un adjunto listado en
  `#contenedor-adjuntos-ticket`, abriendo `#modal-adjunto-tarea`
- **THEN** `#modal-adjunto-tarea` se muestra completo y por encima de `#modal-detalle-tarea`

### Requirement: Modal de eliminar adjunto por encima del modal de ver adjunto
Cuando `#modal-elim-adjunto` está presente/activo junto con `#modal-adjunto-tarea` (y por lo tanto
también con `#modal-detalle-tarea`), el sistema SHALL mostrar `#modal-elim-adjunto` completo y por
encima de `#modal-adjunto-tarea`, que a su vez permanece por encima de `#modal-detalle-tarea`.

#### Scenario: Confirmar el borrado de un adjunto desde el modal de ver adjunto
- **WHEN** el usuario tiene `#modal-adjunto-tarea` abierto (sobre `#modal-detalle-tarea`) y dispara
  la confirmación de borrado, abriendo `#modal-elim-adjunto`
- **THEN** `#modal-elim-adjunto` se muestra completo y por encima de `#modal-adjunto-tarea`

### Requirement: Modal de adjuntar archivos por encima del detalle
Cuando `#modal-adjuntar-archivos-tarea` y `#modal-detalle-tarea` están ambos presentes/activos en el
DOM, el sistema SHALL mostrar `#modal-adjuntar-archivos-tarea` completo y por encima de
`#modal-detalle-tarea` y de su backdrop.

#### Scenario: Agregar un adjunto desde el detalle de la tarea
- **WHEN** el usuario tiene `#modal-detalle-tarea` abierto y hace clic en `#BUTTON_ADJ_ARCHIVOS`,
  abriendo `#modal-adjuntar-archivos-tarea`
- **THEN** `#modal-adjuntar-archivos-tarea` se muestra completo y por encima de
  `#modal-detalle-tarea`

### Requirement: Modal de editar descripción por encima del detalle
Cuando `#modal-editar-desc` y `#modal-detalle-tarea` están ambos presentes/activos en el DOM, el
sistema SHALL mostrar `#modal-editar-desc` completo y por encima de `#modal-detalle-tarea` y de su
backdrop.

#### Scenario: Editar la descripción desde el detalle de la tarea
- **WHEN** el usuario tiene `#modal-detalle-tarea` abierto y dispara `abrirModalEdicion()` desde el
  panel "Descripcion", abriendo `#modal-editar-desc`
- **THEN** `#modal-editar-desc` se muestra completo y por encima de `#modal-detalle-tarea`

### Requirement: Modal de derivar por encima del detalle
Cuando `#modal-derivar` y `#modal-detalle-tarea` están ambos presentes/activos en el DOM, el sistema
SHALL mostrar `#modal-derivar` completo y por encima de `#modal-detalle-tarea` y de su backdrop.

#### Scenario: Derivar la tarea a otro desarrollador desde el detalle
- **WHEN** el usuario tiene `#modal-detalle-tarea` abierto y hace clic en "Derivar a otro
  desarrollador" (`#CONTROL_FORM_17042393`), abriendo `#modal-derivar`
- **THEN** `#modal-derivar` se muestra completo y por encima de `#modal-detalle-tarea`

### Requirement: Modal de agenda/planificación por encima del detalle
Cuando `#modal-agenda-tarea` y `#modal-detalle-tarea` están ambos presentes/activos en el DOM, el
sistema SHALL mostrar `#modal-agenda-tarea` completo y por encima de `#modal-detalle-tarea` y de su
backdrop.

#### Scenario: Agendar la tarea desde el detalle
- **WHEN** el usuario tiene `#modal-detalle-tarea` abierto y hace clic en `#btn-ver-agenda`
  (`abrirModalAgendaTarea()`), abriendo `#modal-agenda-tarea`
- **THEN** `#modal-agenda-tarea` se muestra completo y por encima de `#modal-detalle-tarea`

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
