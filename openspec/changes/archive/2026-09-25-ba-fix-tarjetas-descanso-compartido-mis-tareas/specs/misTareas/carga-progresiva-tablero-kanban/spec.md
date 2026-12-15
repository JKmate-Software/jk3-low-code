## MODIFIED Requirements

### Requirement: Integridad de datos y comportamiento existente con carga progresiva
La carga progresiva por columna SHALL preservar sin cambios: `window.tareasMap` (indexado por una
clave compuesta `COD_ASIGNACION_JK3 + COD_DESARROLLADOR`, con una entrada por cada tarjeta
renderizada, sin importar si esa tarjeta ya fue pintada), el drag & drop entre columnas vía
`Sortable` (`group: 'kanban-shared'`), los timers de tarea en curso, los filtros/búsqueda
existentes y la actualización de estado de una tarea. Para una tarea normal (no compartida),
`window.tareasMap` SHALL seguir teniendo una única entrada por `COD_ASIGNACION_JK3`, sin
duplicados ni faltantes tras cargar varios lotes sucesivos en una misma columna. Cuando una misma
tarea de descanso (`ES_DESCANSO`) está activa simultáneamente para varios desarrolladores,
`window.tareasMap` SHALL contener una entrada distinta por cada desarrollador activo para ese
mismo `COD_ASIGNACION_JK3`, cada una indexada por su propia clave compuesta.

#### Scenario: Arrastrar una tarjeta ya renderizada entre columnas
- **WHEN** el usuario arrastra con `Sortable` una tarjeta que ya fue renderizada (esté en el primer
  lote o en uno posterior) hacia otra columna
- **THEN** el drag & drop se comporta igual que antes de introducir la carga progresiva, y
  `window.tareasMap` sigue resolviendo correctamente esa tarea por su clave compuesta
  `COD_ASIGNACION_JK3 + COD_DESARROLLADOR`

#### Scenario: Varios lotes sucesivos en la misma columna
- **WHEN** se cargan dos o más lotes sucesivos de la misma columna a medida que el usuario scrollea
- **THEN** el conjunto final de tarjetas renderizadas en esa columna coincide exactamente, sin
  duplicados ni faltantes, con las tareas de esa columna recibidas de `GET_ASIGNACION_DESARROLLADORES`

#### Scenario: Varios desarrolladores comparten la misma tarea de descanso activa
- **WHEN** `recargarTareas()` procesa una tarea con `ES_DESCANSO` verdadero que tiene N
  desarrolladores distintos con fila activa simultánea en `GET_ACTUAL_HORARIOS_DES` para el mismo
  `COD_ASIGNACION_JK3`
- **THEN** `window.tareasMap` termina con N entradas distintas para ese `COD_ASIGNACION_JK3` (una
  por cada `COD_DESARROLLADOR`), en vez de colapsar a una sola entrada
