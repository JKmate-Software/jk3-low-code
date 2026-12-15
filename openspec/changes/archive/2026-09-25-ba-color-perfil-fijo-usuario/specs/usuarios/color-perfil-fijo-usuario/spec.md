## Purpose

Asignar automáticamente a cada usuario un color de perfil fijo e inmutable, tomado de una paleta fija
de 32 colores con reparto parejo por rondas, y mostrarlo en todos los puntos de tickets/tareas donde
hoy se identifica al usuario con un indicador genérico.

## ADDED Requirements

### Requirement: Paleta fija de colores
El sistema SHALL usar como paleta de asignación exactamente estos 32 colores hexadecimales (en este
orden, sin agregar ni quitar valores): `#26A69A`, `#F44336`, `#7E57C2`, `#03A9F4`, `#FF9800`,
`#9CCC65`, `#E91E63`, `#795548`, `#42A5F5`, `#CDDC39`, `#673AB7`, `#FF7043`, `#00BCD4`, `#5C6BC0`,
`#4CAF50`, `#EF5350`, `#FFC107`, `#AB47BC`, `#29B6F6`, `#8D6E63`, `#EC407A`, `#2196F3`, `#D4E157`,
`#9C27B0`, `#66BB6A`, `#FF5722`, `#3F51B5`, `#8BC34A`, `#26C6DA`, `#FFCA28`, `#009688`, `#FFA726`.

#### Scenario: La paleta tiene exactamente 32 valores válidos
- **WHEN** se lista la paleta usada por la asignación de color
- **THEN** contiene exactamente 32 colores hexadecimales válidos (`#RRGGBB`), sin duplicados

### Requirement: Asignación automática al crear un usuario
Al crearse un usuario nuevo sin `COLOR_PERFIL` cargado, el sistema SHALL asignarle automáticamente un
color de la paleta, sin intervención manual, antes de que el usuario quede disponible en tickets o
tareas.

#### Scenario: Alta de usuario dispara la asignación
- **WHEN** se da de alta un usuario nuevo y no se especificó `COLOR_PERFIL`
- **THEN** el usuario queda persistido con un `COLOR_PERFIL` no nulo, tomado de la paleta fija

### Requirement: Backfill de usuarios existentes sin color
El sistema SHALL asignar color automáticamente a todo usuario existente con `COLOR_PERFIL` nulo,
mediante un proceso de backfill de una sola corrida, sin requerir que un operador elija el color de
cada usuario uno por uno.

#### Scenario: Backfill sobre usuarios sin color cargado
- **WHEN** corre el proceso de backfill sobre la tabla de usuarios
- **THEN** todo usuario que tenía `COLOR_PERFIL` nulo queda con un `COLOR_PERFIL` no nulo asignado
  desde la paleta fija, y ningún usuario que ya tenía `COLOR_PERFIL` cargado cambia su valor

### Requirement: Reparto parejo por rondas
El mecanismo de asignación SHALL elegir, para cada asignación nueva, un color al azar entre los
colores de la paleta con la menor cantidad de usuarios asignados en ese momento (los "aún no usados
en la ronda actual"), de forma que, dentro de una misma ronda completa, ningún color de la paleta
tenga 2 o más asignaciones de diferencia respecto del color menos usado.

#### Scenario: Todos los colores de la paleta ya tienen al menos una asignación
- **WHEN** los 32 colores de la paleta ya fueron asignados al menos una vez (se completó una ronda) y
  se da de alta un usuario nuevo
- **THEN** el nuevo usuario puede recibir cualquiera de los 32 colores (se abre una ronda nueva),
  priorizando los colores con menor cantidad de asignaciones acumuladas

#### Scenario: Hay colores todavía sin usar en la ronda actual
- **WHEN** al menos un color de la paleta tiene menos asignaciones que el resto y se da de alta un
  usuario nuevo
- **THEN** el color asignado al nuevo usuario es uno de los que tienen la menor cantidad de
  asignaciones en ese momento

### Requirement: Color inmutable una vez asignado
Una vez que un usuario tiene `COLOR_PERFIL` cargado, el sistema SHALL NOT modificarlo, ni siquiera al
volver a ejecutar el proceso de asignación o el backfill.

#### Scenario: Re-ejecutar la asignación no cambia un color ya cargado
- **WHEN** un usuario ya tiene `COLOR_PERFIL` asignado y se vuelve a correr el proceso de asignación
  (por ejemplo, el backfill, o el alta de otro usuario)
- **THEN** el `COLOR_PERFIL` de ese usuario permanece exactamente igual al valor previo

### Requirement: Propagación del color en los puntos de identificación de usuario
En cada uno de los siguientes puntos de UI, el sistema SHALL mostrar el `COLOR_PERFIL` del usuario
correspondiente en el indicador/avatar que hoy usa un círculo azul genérico: ABM/detalle de ticket,
chat de ticket interno, chat de la tarea, círculo de "pendientes por responsable", card de usuario en
"Mis tareas", indicador de usuario en "otras tareas del ticket".

#### Scenario: El indicador de usuario usa su color de perfil
- **WHEN** se renderiza el indicador/avatar de un usuario en cualquiera de los 6 puntos listados
- **THEN** el color de ese indicador es el `COLOR_PERFIL` del usuario representado, no un color azul
  genérico fijo

#### Scenario: Distintos usuarios en la misma pantalla se distinguen por color
- **WHEN** una misma pantalla (por ejemplo, "otras tareas del ticket") muestra indicadores de más de
  un usuario
- **THEN** cada indicador usa el `COLOR_PERFIL` propio de su usuario, no un color compartido entre
  usuarios distintos
