# tarjetas-descanso-compartido Specification

## Purpose

Garantiza que, en el tablero de `170421183-misTareas`, una tarea de descanso compartida por varios
desarrolladores simultáneamente muestre una tarjeta independiente por cada uno en la columna
`EN_CURSO`, en vez de colapsar a una sola tarjeta que oculta al resto.

## Requirements

### Requirement: Una tarjeta por desarrollador en descanso compartido
Cuando una tarea con `ES_DESCANSO` verdadero tiene más de un desarrollador con fila activa
simultánea en `GET_ACTUAL_HORARIOS_DES` para el mismo `COD_ASIGNACION_JK3`, la columna `EN_CURSO`
del tablero de `170421183-misTareas` SHALL renderizar una tarjeta (`construirTarea(tarea)`) por
cada uno de esos desarrolladores activos, en vez de una sola tarjeta para el conjunto.

#### Scenario: Cuatro desarrolladores en el mismo descanso compartido
- **WHEN** `recargarTareas()` procesa un `COD_ASIGNACION_JK3` de descanso (`ES_DESCANSO=1`) con 4
  desarrolladores distintos con fila activa simultánea en `GET_ACTUAL_HORARIOS_DES`
- **THEN** la columna `EN_CURSO` muestra 4 tarjetas para ese descanso, una por desarrollador, y
  ningún desarrollador activo queda sin tarjeta visible

#### Scenario: Descanso sin compartir (un solo desarrollador activo)
- **WHEN** `recargarTareas()` procesa un `COD_ASIGNACION_JK3` de descanso con un único desarrollador
  con fila activa
- **THEN** la columna `EN_CURSO` muestra exactamente 1 tarjeta para ese descanso, igual que el
  comportamiento actual

### Requirement: Identidad propia por tarjeta de descanso compartido
Cada tarjeta renderizada para un descanso compartido SHALL mantener su propia identidad de cara a
`window.tareasMap`, click/detalle y drag & drop (`Sortable`), de forma que interactuar con la
tarjeta de un desarrollador nunca opere sobre los datos de otro desarrollador que comparte el
mismo `COD_ASIGNACION_JK3`.

#### Scenario: Click en el detalle de una tarjeta de descanso compartido
- **WHEN** el usuario hace click para ver el detalle de una de las N tarjetas de un mismo descanso
  compartido
- **THEN** el detalle mostrado corresponde al desarrollador dueño de esa tarjeta puntual, no a
  otro desarrollador que comparte el mismo descanso

#### Scenario: Drag & drop sobre una tarjeta de descanso compartido
- **WHEN** el usuario arrastra una de las N tarjetas de un mismo descanso compartido hacia otra
  columna o posición
- **THEN** la operación de drag & drop (bloqueo de salida de `EN_CURSO`, reordenamiento, etc.) se
  resuelve contra los datos del desarrollador dueño de la tarjeta arrastrada, sin afectar ni leer
  los datos de las demás tarjetas del mismo descanso compartido
