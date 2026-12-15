# color-perfil-fijo-usuario Specification

## Purpose

Asignar automáticamente a cada usuario un color de perfil fijo e inmutable, tomado de una paleta fija
de 32 colores con reparto parejo por rondas, y mostrarlo en todos los puntos de tickets/tareas donde
hoy se identifica al usuario con un indicador genérico.

## Requirements

### Requirement: Paleta fija de colores
El sistema SHALL usar como paleta de asignación exactamente estos 32 colores hexadecimales (en este
orden, sin agregar ni quitar valores): `#26A69A`, `#F44336`, `#7E57C2`, `#03A9F4`, `#FF9800`,
`#9CCC65`, `#E91E63`, `#795548`, `#42A5F5`, `#CDDC39`, `#673AB7`, `#FF7043`, `#00BCD4`, `#5C6BC0`,
`#4CAF50`, `#EF5350`, `#FFC107`, `#AB47BC`, `#29B6F6`, `#8D6E63`, `#EC407A`, `#2196F3`, `#D4E157`,
`#9C27B0`, `#66BB6A`, `#FF5722`, `#3F51B5`, `#8BC34A`, `#26C6DA`, `#FFCA28`, `#009688`, `#FFA726`.

#### Scenario: La paleta tiene exactamente 32 valores válidos
- **WHEN** se lista la paleta usada por `PRV_ASIG_COLOR_PERFIL_JK`
- **THEN** contiene exactamente 32 colores hexadecimales válidos (`#RRGGBB`), sin duplicados

### Requirement: Asignación automática al crear un usuario
Al loguearse un usuario de la tabla `USUARIOS` (o de `DESARROLLADORES`) sin `COLOR_PERFIL_JK`
cargado, el sistema SHALL asignarle automáticamente un color de la paleta mediante
`PRV_ASIG_COLOR_PERFIL_JK`, invocado desde `PROC_GET_USUARIO_JK3` (usuarios) y `PROC_GET_DESARROLLADORES`
(desarrolladores), sin intervención manual, antes de que el usuario quede disponible en tickets o
tareas.

#### Scenario: Login de usuario sin color dispara la asignación
- **WHEN** un usuario de `USUARIOS` sin `COLOR_PERFIL_JK` invoca `PROC_GET_USUARIO_JK3` (login)
- **THEN** el usuario queda persistido con un `COLOR_PERFIL_JK` no nulo, tomado de la paleta fija, y
  devuelto en la misma respuesta

#### Scenario: Login de desarrollador sin color dispara la asignación
- **WHEN** un registro de `DESARROLLADORES` sin `COLOR_PERFIL_JK` es resuelto por
  `PROC_GET_DESARROLLADORES`
- **THEN** el registro queda persistido con un `COLOR_PERFIL_JK` no nulo, tomado de la paleta fija

### Requirement: Identidad compartida entre USUARIOS y DESARROLLADORES
Cuando la misma persona existe tanto en `USUARIOS` como en `DESARROLLADORES` (vinculados por alias/
nombre de búsqueda), `PRV_ASIG_COLOR_PERFIL_JK` SHALL reusar el `COLOR_PERFIL_JK` ya asignado a esa
persona en cualquiera de las dos tablas antes de sortear un color nuevo, usando un pool combinado de
asignaciones entre ambas tablas.

#### Scenario: Misma persona en ambas tablas obtiene el mismo color
- **WHEN** una persona tiene registro tanto en `USUARIOS` como en `DESARROLLADORES` y uno de los dos
  ya tiene `COLOR_PERFIL_JK` asignado
- **THEN** al asignarse el color en la otra tabla, `PRV_ASIG_COLOR_PERFIL_JK` reutiliza el mismo
  `COLOR_PERFIL_JK`, sin sortear uno distinto

### Requirement: Backfill de usuarios y desarrolladores existentes sin color
El sistema SHALL asignar color automáticamente a todo registro existente de `USUARIOS` o
`DESARROLLADORES` con `COLOR_PERFIL_JK` nulo, mediante un proceso de backfill de una sola corrida, sin
requerir que un operador elija el color de cada usuario uno por uno.

#### Scenario: Backfill sobre usuarios y desarrolladores sin color cargado
- **WHEN** corre el proceso de backfill sobre `USUARIOS` y `DESARROLLADORES`
- **THEN** todo registro que tenía `COLOR_PERFIL_JK` nulo queda con un `COLOR_PERFIL_JK` no nulo
  asignado desde la paleta fija (reusando el de la misma persona en la otra tabla cuando corresponda),
  y ningún registro que ya tenía `COLOR_PERFIL_JK` cargado cambia su valor

### Requirement: Reparto parejo por rondas
`PRV_ASIG_COLOR_PERFIL_JK` SHALL elegir, para cada asignación nueva, un color al azar entre los
colores de la paleta con la menor cantidad de asignaciones actuales en el pool combinado de
`USUARIOS` + `DESARROLLADORES` (los "aún no usados en la ronda actual"), de forma que, dentro de una
misma ronda completa, ningún color de la paleta tenga 2 o más asignaciones de diferencia respecto del
color menos usado.

#### Scenario: Todos los colores de la paleta ya tienen al menos una asignación
- **WHEN** los 32 colores de la paleta ya fueron asignados al menos una vez (se completó una ronda) y
  se asigna color a un nuevo registro
- **THEN** el nuevo registro puede recibir cualquiera de los 32 colores (se abre una ronda nueva),
  priorizando los colores con menor cantidad de asignaciones acumuladas

#### Scenario: Hay colores todavía sin usar en la ronda actual
- **WHEN** al menos un color de la paleta tiene menos asignaciones que el resto y se asigna color a un
  nuevo registro
- **THEN** el color asignado es uno de los que tienen la menor cantidad de asignaciones en ese momento

### Requirement: Color inmutable una vez asignado
Una vez que un registro de `USUARIOS` o `DESARROLLADORES` tiene `COLOR_PERFIL_JK` cargado, el sistema
SHALL NOT modificarlo, ni siquiera al volver a ejecutar `PRV_ASIG_COLOR_PERFIL_JK` o el backfill.

#### Scenario: Re-ejecutar la asignación no cambia un color ya cargado
- **WHEN** un registro ya tiene `COLOR_PERFIL_JK` asignado y se vuelve a invocar
  `PRV_ASIG_COLOR_PERFIL_JK` (por ejemplo, vía el backfill, o el login de otro usuario)
- **THEN** el `COLOR_PERFIL_JK` de ese registro permanece exactamente igual al valor previo

### Requirement: Propagación del color en los puntos de identificación de usuario
En cada uno de los siguientes puntos de UI, el sistema SHALL mostrar el `COLOR_PERFIL_JK` del usuario
correspondiente (con fallback `#3B82F6` si viniera nulo) en el indicador/avatar que hoy usa un
círculo azul genérico:

- ABM/detalle de ticket (`170421168-detalleTicket`, `PROC_GET_HITOS_TICKET_PORTAL`,
  `construirMensaje` en `eventos/170421168-FORM_SCRIPTS.js`)
- Chat de ticket interno (`170421176-detalleTicketInterno`, mismo `PROC_GET_HITOS_TICKET_PORTAL`,
  `construirMensaje` en `eventos/170421176-FORM_SCRIPTS.js`)
- Chat de la tarea (`170421183-misTareas`, `PROC_GET_MENSAJES_ASIGNACION`)
- Círculo de "pendientes por responsable" (`170421174-dashboardTicketsInterno`,
  `PROC_GET_PEND_X_RESP`, `pendientesPorResponsable` en `eventos/170421174-FORM_SCRIPTS.js`)
- Card de usuario en "Mis tareas" — tablero kanban (`170421183-misTareas`,
  `GET_ASIGNACION_DESARROLLADORES` con `COLOR_PERFIL_JK_ACTUAL`, y `GET_ACTUAL_HORARIOS_DES` con el
  mismo campo para las tarjetas de "descanso"/EN_CURSO)
- Indicador de usuario en "otras tareas del ticket" (`170421183-misTareas`,
  `PROC_GET_TAREAS_ASOCIADAS`, `cargarPendientes` en `eventos/170421183-FORM_SCRIPTS.js`)
- Avatares de "Mejor Desarrollador" y "Destrabó el más viejo" en el bloque "Reconocimiento de la
  semana" (`170421184-dashboardDesarrollo`, `PROC_GET_DASH_DES_RECONOC` con
  `MEJOR_DEV_COLOR_PERFIL_JK` / `TICKET_VIEJO_COLOR_PERFIL_JK`, `pintarReconocimientoSemana` en
  `eventos/170421184-FORM_SCRIPTS.js`)

#### Scenario: El indicador de usuario usa su color de perfil
- **WHEN** se renderiza el indicador/avatar de un usuario en cualquiera de los 7 puntos listados
- **THEN** el color de ese indicador es el `COLOR_PERFIL_JK` del usuario representado, no un color
  azul genérico fijo

#### Scenario: Distintos usuarios en la misma pantalla se distinguen por color
- **WHEN** una misma pantalla (por ejemplo, "otras tareas del ticket") muestra indicadores de más de
  un usuario
- **THEN** cada indicador usa el `COLOR_PERFIL_JK` propio de su usuario, no un color compartido entre
  usuarios distintos

#### Scenario: Los avatares de reconocimiento semanal usan el color de perfil real
- **WHEN** se renderizan los avatares de "Mejor Desarrollador" y "Destrabó el más viejo" en el
  bloque "Reconocimiento de la semana" de `170421184-dashboardDesarrollo`
- **THEN** cada avatar usa el `COLOR_PERFIL_JK` del desarrollador que representa (fallback
  `#3B82F6` si viniera nulo), no el gris fijo `#F1F5F9` que usaban antes
