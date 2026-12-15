# validacion-dueno-tarea Specification

## Purpose

Evita que un usuario distinto al dueño de una tarea del tablero `170421183-misTareas` pueda
iniciarla, detenerla o moverla (drag and drop, incluido reordenar) una vez que la vista combinada del
admin permite verla en el tablero de otro desarrollador.

## Requirements

### Requirement: Sólo el dueño de la tarea puede cambiar su estado
Al invocar `CAMBIAR_ESTADO_ASIGNACION` para iniciar, detener o mover una tarea entre columnas, el
procedure SHALL validar que el `P_COD_DESARROLLADOR` recibido coincide con el `COD_DESARROLLADOR`
real de la fila en `ASIGNACION_JK3`. Si no coincide, el procedure SHALL devolver un error en el
contrato `RESULTADO`/`MENSAJE_ERROR` sin aplicar ningún cambio de estado.

#### Scenario: Un admin intenta cambiar el estado de una tarea ajena
- **WHEN** un usuario admin, viendo el tablero de otro desarrollador desde la vista combinada o
  filtrada, invoca `CAMBIAR_ESTADO_ASIGNACION` sobre una tarea cuyo `COD_DESARROLLADOR` no es el
  suyo
- **THEN** el procedure devuelve error y la tarea no cambia de estado en la base

#### Scenario: El dueño de la tarea puede cambiar su estado con normalidad
- **WHEN** el propio desarrollador dueño de una tarea invoca `CAMBIAR_ESTADO_ASIGNACION` sobre ella
- **THEN** el procedure aplica el cambio de estado con normalidad, igual que antes de este cambio

### Requirement: Sólo el dueño de la tarea puede reordenarla o moverla de columna
Al invocar `SET_ORDEN_KANBAN_ASIGNACION`, el procedure SHALL validar que el `P_COD_DESARROLLADOR`
recibido coincide con el `COD_DESARROLLADOR` real de la fila en `ASIGNACION_JK3`. Si no coincide, el
procedure SHALL devolver un error en el contrato `RESULTADO`/`MENSAJE_ERROR` sin aplicar ningún
cambio de orden ni de columna.

#### Scenario: Un admin intenta reordenar o mover una tarea ajena
- **WHEN** un usuario admin, viendo el tablero de otro desarrollador, invoca
  `SET_ORDEN_KANBAN_ASIGNACION` sobre una tarea cuyo `COD_DESARROLLADOR` no es el suyo
- **THEN** el procedure devuelve error y ni el orden ni la columna de la tarea cambian en la base

#### Scenario: El dueño de la tarea puede reordenarla o moverla con normalidad
- **WHEN** el propio desarrollador dueño de una tarea invoca `SET_ORDEN_KANBAN_ASIGNACION` sobre ella
- **THEN** el procedure aplica el cambio con normalidad, igual que antes de este cambio

### Requirement: El tablero informa el rechazo sin dejar la interfaz inconsistente
Cuando el JS de `170421183-misTareas` recibe el error de no-dueño desde `CAMBIAR_ESTADO_ASIGNACION` o
`SET_ORDEN_KANBAN_ASIGNACION`, el sistema SHALL mostrar un `BSNotify` de error indicando que la tarea
no pertenece al usuario, y SHALL revertir cualquier cambio visual optimista (la tarjeta vuelve a su
columna y posición de origen) sin dejarla en un estado intermedio.

#### Scenario: El intento rechazado no deja la tarjeta movida visualmente
- **WHEN** el drag and drop de una tarea ajena es rechazado por el procedure correspondiente
- **THEN** aparece un `BSNotify` de error y la tarjeta vuelve a mostrarse en su columna y posición
  original, sin reflejar el movimiento intentado

### Requirement: Iniciar o detener una tarea ajena no abre el modal correspondiente
Al arrastrar una tarea hacia o desde la columna `EN_CURSO` (iniciar o detener), si el
`COD_DESARROLLADOR` real de esa tarea no coincide con el usuario logueado, el sistema SHALL cancelar
el movimiento sin abrir `modal-iniciar`/`modal-detener` y SHALL mostrar de inmediato un `BSNotify` de
error indicando que la tarea no pertenece al usuario. Este chequeo es una mejora de UX del lado
cliente -- no reemplaza la validación server-side de `CAMBIAR_ESTADO_ASIGNACION`/
`SET_ORDEN_KANBAN_ASIGNACION`, que sigue siendo la única fuente de verdad ante una llamada directa al
webservice.

#### Scenario: Arrastrar hacia EN_CURSO una tarea ajena no abre el modal de iniciar
- **WHEN** un usuario admin, viendo el tablero de otro desarrollador desde la vista combinada o
  filtrada, arrastra una tarea ajena hacia la columna `EN_CURSO`
- **THEN** `modal-iniciar` no se abre, aparece un `BSNotify` de error y la tarjeta vuelve a su
  columna y posición original

#### Scenario: Arrastrar fuera de EN_CURSO una tarea ajena no abre el modal de detener
- **WHEN** un usuario admin, viendo el tablero de otro desarrollador, arrastra una tarea ajena que
  está en `EN_CURSO` hacia cualquier otra columna
- **THEN** `modal-detener` no se abre, aparece un `BSNotify` de error y la tarjeta vuelve a su
  columna y posición original

#### Scenario: Mover una tarea propia hacia o desde EN_CURSO sigue abriendo el modal con normalidad
- **WHEN** el propio desarrollador dueño de una tarea la arrastra hacia o desde `EN_CURSO`
- **THEN** el modal correspondiente (`modal-iniciar`/`modal-detener`) se abre igual que antes de
  este cambio
