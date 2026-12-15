# fecha-compromiso-tarea Specification

## Purpose

Permitir que una tarea de desarrollador (`ASIGNACION_JK3`) tenga una fecha de compromiso opcional,
persistida en base y disponible tanto al leer como al crear o editar la tarea.

## Requirements

### Requirement: Persistencia de la fecha de compromiso en ASIGNACION_JK3
La tabla `ASIGNACION_JK3` SHALL tener la columna `FECHA_COMPROMISO` de tipo `TIMESTAMP`, nullable,
para registrar la fecha de compromiso de una tarea.

#### Scenario: Tarea sin fecha de compromiso cargada
- **WHEN** se consulta una fila de `ASIGNACION_JK3` que nunca recibió un valor de
  `FECHA_COMPROMISO`
- **THEN** el campo `FECHA_COMPROMISO` es `NULL` y no genera error en ninguna operación de
  lectura, alta o edición sobre esa fila

### Requirement: GET_ASIGNACION_DESARROLLADORES expone la fecha de compromiso
El procedure `GET_ASIGNACION_DESARROLLADORES` SHALL devolver el campo `FECHA_COMPROMISO` de cada
tarea, tanto cuando lista todas las tareas de un desarrollador como cuando filtra una tarea
puntual con `IN_COD_ASIGNACION_JK3`.

#### Scenario: Listado de tareas de un desarrollador
- **WHEN** se ejecuta `GET_ASIGNACION_DESARROLLADORES` sin `IN_COD_ASIGNACION_JK3`
- **THEN** cada fila del resultado incluye `FECHA_COMPROMISO`, con el valor persistido en
  `ASIGNACION_JK3` (o `NULL` si no fue cargado)

#### Scenario: Detalle de una tarea puntual
- **WHEN** se ejecuta `GET_ASIGNACION_DESARROLLADORES` con `IN_COD_ASIGNACION_JK3` apuntando a una
  tarea existente
- **THEN** la fila devuelta incluye `FECHA_COMPROMISO` con el valor persistido en
  `ASIGNACION_JK3` para esa tarea

### Requirement: SET_ASIGNACION_JK3 persiste la fecha de compromiso al crear
El procedure `SET_ASIGNACION_JK3` SHALL aceptar un parámetro de entrada `FECHA_COMPROMISO`
(nullable) y persistirlo en el `INSERT` sobre `ASIGNACION_JK3`.

#### Scenario: Alta de tarea con fecha de compromiso
- **WHEN** se ejecuta `SET_ASIGNACION_JK3` pasando un valor en `FECHA_COMPROMISO`
- **THEN** la fila insertada en `ASIGNACION_JK3` queda con ese mismo valor en
  `FECHA_COMPROMISO`

#### Scenario: Alta de tarea sin fecha de compromiso
- **WHEN** se ejecuta `SET_ASIGNACION_JK3` sin pasar `FECHA_COMPROMISO` (o pasando `NULL`)
- **THEN** la fila insertada en `ASIGNACION_JK3` queda con `FECHA_COMPROMISO` en `NULL` y el resto
  del alta se completa sin error

### Requirement: UDP_ASIGNACION_JK3 persiste la fecha de compromiso al editar
El procedure `UDP_ASIGNACION_JK3` SHALL aceptar un parámetro de entrada `FECHA_COMPROMISO`
(nullable) y persistirlo en el `UPDATE` sobre `ASIGNACION_JK3`.

#### Scenario: Edición de tarea que carga una fecha de compromiso
- **WHEN** se ejecuta `UDP_ASIGNACION_JK3` sobre una tarea existente pasando un valor en
  `FECHA_COMPROMISO`
- **THEN** la fila actualizada en `ASIGNACION_JK3` queda con ese mismo valor en
  `FECHA_COMPROMISO`

#### Scenario: Edición de tarea que no toca la fecha de compromiso
- **WHEN** se ejecuta `UDP_ASIGNACION_JK3` sobre una tarea existente sin modificar
  `FECHA_COMPROMISO`
- **THEN** el valor de `FECHA_COMPROMISO` previamente persistido en `ASIGNACION_JK3` para esa
  tarea no cambia

### Requirement: Mis Tareas expone un input de fecha para la fecha de compromiso
El formulario "Mis Tareas" (`170421183-misTareas`) SHALL mostrar un input de tipo fecha en el
modal de alta/edición de tarea para cargar o editar `FECHA_COMPROMISO`.

#### Scenario: Alta de tarea nueva
- **WHEN** se abre el modal de alta de una tarea nueva
- **THEN** el input de fecha de compromiso está disponible y, si se completa, su valor viaja a
  `SET_ASIGNACION_JK3`

#### Scenario: Edición de tarea existente con fecha ya cargada
- **WHEN** se abre el modal de edición de una tarea que ya tiene `FECHA_COMPROMISO` persistida
- **THEN** el input de fecha se precarga con ese valor

#### Scenario: Edición de tarea existente sin fecha cargada
- **WHEN** se abre el modal de edición de una tarea sin `FECHA_COMPROMISO` persistida
- **THEN** el input de fecha aparece vacío y no bloquea el guardado si se deja vacío
