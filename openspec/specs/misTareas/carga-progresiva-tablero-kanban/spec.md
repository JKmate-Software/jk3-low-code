# carga-progresiva-tablero-kanban Specification

## Purpose

Carga y renderiza por lotes las tarjetas de cada columna del tablero Kanban de `170421183-misTareas`,
para que el tiempo de render inicial y la fluidez del scroll no se degraden cuando un desarrollador
tiene un número grande de tareas asignadas.

## Requirements

### Requirement: Render inicial paginado por columna
Al ejecutarse `recargarTareas()`, cada columna del tablero (`.kanban-list`) SHALL renderizar
inicialmente solo el primer lote de tarjetas (tamaño de lote configurable, ej. 20), construidas con
`construirTarea(tarea)` a partir del resultado de `GET_ASIGNACION_DESARROLLADORES`, en vez de insertar
de una sola vez todas las tareas de esa columna.

#### Scenario: Una columna con más tareas que el tamaño de lote
- **WHEN** `recargarTareas()` procesa una columna (ej. `INICIADA`) que tiene más tareas que el tamaño
  de lote configurado
- **THEN** solo se appendean al `.kanban-list` correspondiente las primeras `tamañoLote` tarjetas, y el
  resto queda pendiente de cargar por scroll

### Requirement: Carga del siguiente lote por scroll dentro de la columna
Mientras el usuario hace scroll dentro del contenedor de una columna (`.kanban-list`) y se acerca al
final de las tarjetas ya renderizadas, el sistema SHALL renderizar el siguiente lote pendiente de esa
misma columna, repitiendo el proceso hasta que no queden más tarjetas por agregar.

#### Scenario: El usuario scrollea hasta cerca del final de una columna con lotes pendientes
- **WHEN** el usuario scrollea dentro de `.kanban-list` de una columna que todavía tiene tarjetas sin
  renderizar y se acerca al final de las ya renderizadas
- **THEN** se appendea el siguiente lote pendiente de esa columna a continuación de las tarjetas
  existentes, sin afectar las demás columnas

#### Scenario: Se agotan los lotes de una columna
- **WHEN** el usuario scrollea hasta el final de una columna y ya se renderizó su última tarjeta
  pendiente
- **THEN** no se dispara ninguna carga adicional para esa columna ni se muestra su indicador de carga

### Requirement: Estado de paginación independiente por columna
El sistema SHALL mantener, para cada columna del tablero, su propio puntero de paginación (cuántas
tarjetas de esa columna ya están renderizadas y si quedan más por cargar), de forma que hacer scroll o
cargar lotes en una columna no afecte el estado de paginación de las demás.

#### Scenario: Scroll en una columna no altera el estado de otra
- **WHEN** el usuario scrollea y dispara la carga de un lote adicional en la columna `INICIADA`
- **THEN** el puntero de paginación y las tarjetas ya renderizadas de las demás columnas (ej.
  `EN_CURSO`, `FINALIZADA`) permanecen sin cambios

### Requirement: Columnas con menos tareas que el tamaño de lote
Si una columna tiene menos tareas que el tamaño de lote configurado, el sistema SHALL renderizarlas
todas de entrada, sin dejar tarjetas pendientes de scroll para esa columna.

#### Scenario: Columna con pocas tareas
- **WHEN** `recargarTareas()` procesa una columna que tiene menos tareas que el tamaño de lote
  configurado
- **THEN** todas las tarjetas de esa columna quedan renderizadas en el primer ciclo y no se activa
  ningún indicador de carga por scroll para esa columna

### Requirement: Indicador de carga durante la obtención de un lote adicional
Si la carga de un lote adicional demora lo suficiente como para ser perceptible, la columna
correspondiente SHALL mostrar un indicador de carga al pie de `.kanban-list` mientras dura esa carga, y
ocultarlo una vez que el lote queda renderizado.

#### Scenario: Carga de un lote adicional con demora perceptible
- **WHEN** se dispara la carga del siguiente lote de una columna y esa carga toma un tiempo
  perceptible para el usuario
- **THEN** se muestra un indicador de carga al pie de esa columna hasta que el lote nuevo queda
  renderizado, momento en el que el indicador se oculta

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

### Requirement: Contador de columna refleja el total real, no solo lo renderizado
`actualizarContadores()` SHALL seguir contando, para cada columna, el total real de tareas de esa
columna según los datos recibidos de `GET_ASIGNACION_DESARROLLADORES`, independientemente de cuántas
tarjetas de esa columna estén renderizadas en el DOM en ese momento.

#### Scenario: Columna con tarjetas aún no renderizadas por scroll pendiente
- **WHEN** una columna tiene 50 tareas pero solo el primer lote (ej. 20) está renderizado en el DOM
- **THEN** el contador de esa columna muestra 50, no 20

### Requirement: Las tareas en curso quedan fuera de la carga progresiva
La(s) tarea(s) en curso que trae `recargarTareaEnCurso()` / `GET_ACTUAL_HORARIOS_DES` SHALL seguir
renderizándose de forma inmediata y completa en su columna correspondiente, sin quedar sujetas a
ningún lote ni puntero de paginación.

#### Scenario: Una tarea en curso se renderiza sin esperar su lote
- **WHEN** `recargarTareas()` procesa una tarea que forma parte de `listaActivas` (tarea en curso)
- **THEN** esa tarjeta se renderiza de inmediato en su columna, sin importar en qué lote caería según
  el orden general de `GET_ASIGNACION_DESARROLLADORES`
