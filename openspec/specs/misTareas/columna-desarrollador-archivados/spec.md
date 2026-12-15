# columna-desarrollador-archivados Specification

## Purpose

Mostrar, solo a usuarios administradores, a qué desarrollador pertenece cada tarea archivada dentro
de `GRID_ARCHIVADOS`, para que puedan identificarlas al usar el filtro de "ver todas las tareas".

## Requirements

### Requirement: Columna "Desarrollador" en GRID_ARCHIVADOS
El sistema SHALL agregar una columna "Desarrollador" a `GRID_ARCHIVADOS` que muestre el nombre del
desarrollador dueño de cada tarea archivada, usando el dato ya disponible en el objeto tarea que
devuelve `GET_ASIGNACION_DESARROLLADORES`.

#### Scenario: Columna muestra el desarrollador de cada tarea archivada
- **WHEN** se puebla `GRID_ARCHIVADOS` con las tareas archivadas de `GET_ASIGNACION_DESARROLLADORES`
- **THEN** cada fila SHALL mostrar en la columna "Desarrollador" el nombre del desarrollador dueño de
  esa tarea

### Requirement: Columna "Desarrollador" visible solo para administradores
El sistema SHALL mostrar la columna "Desarrollador" de `GRID_ARCHIVADOS` únicamente cuando
`_usuario.ES_ADMIN === 1`, siguiendo el mismo patrón de ocultamiento ya usado para `BTN_FILTROS`. Para
cualquier otro valor de `_usuario.ES_ADMIN` (incluido `0`, `undefined` o ausente), la columna SHALL
permanecer oculta.

#### Scenario: Usuario no-admin no ve la columna Desarrollador
- **WHEN** un usuario con `_usuario.ES_ADMIN` distinto de `1` abre el modal Archivados
- **THEN** `GRID_ARCHIVADOS` SHALL NOT mostrar la columna "Desarrollador"

#### Scenario: Usuario admin ve la columna Desarrollador viendo solo sus propias tareas
- **WHEN** un usuario con `_usuario.ES_ADMIN === 1` abre el modal Archivados sin haber usado el
  filtro de "ver todas las tareas"
- **THEN** `GRID_ARCHIVADOS` SHALL mostrar la columna "Desarrollador" con su propio nombre en cada fila

#### Scenario: Usuario admin ve la columna Desarrollador viendo tareas de todos
- **WHEN** un usuario con `_usuario.ES_ADMIN === 1` abre el modal Archivados después de usar el
  filtro para ver tareas de todos los desarrolladores
- **THEN** `GRID_ARCHIVADOS` SHALL mostrar la columna "Desarrollador" con el nombre del desarrollador
  dueño de cada tarea archivada listada
