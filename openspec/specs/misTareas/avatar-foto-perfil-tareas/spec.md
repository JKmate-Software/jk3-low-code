# avatar-foto-perfil-tareas Specification

> **Requisito "combo/selector de desarrollador" -- NO APLICA (auditado al implementar).**
> `CONTROL_FORM_17042369`, `CONTROL_FORM_17042370` y `selDesDerivar` son `<select>` nativos
> poblados por `DATASET` directo a `PROC_GET_DESARROLLADORES` (sin JS de renderizado propio). Un
> `<option>` HTML no puede mostrar una imagen -- confirmado con el desarrollador, se descarta ese
> requisito sin cambio de código asociado. El resto de la capability (agendas, mensajes de
> asignación, tareas asociadas) sí se implementó.

## Purpose

Mostrar la foto de perfil real del usuario, en vez de solo color + iniciales, en el combo de
desarrollador, el panel de agendas, los mensajes de asignación y las tareas asociadas del tablero
de `abm/misTareas`.

## Requirements

### Requirement: Avatar con foto de perfil en el combo/selector de desarrollador
El evento `FORM_SCRIPTS` de `abm/misTareas`, al pintar cada desarrollador devuelto por
`PROC_GET_DESARROLLADORES` (nuevo campo de salida `FOTO_USUARIO`) en los controles
`CONTROL_FORM_17042369`, `CONTROL_FORM_17042370` y `selDesDerivar`, SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL caer
a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío. Esta regla es adicional a
la visibilidad condicional ya definida en `misTareas/icono-perfil-condicional-admin` (no la
reemplaza).

#### Scenario: Desarrollador del combo con foto de perfil cargada
- **WHEN** `PROC_GET_DESARROLLADORES` devuelve un desarrollador con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar mostrado para ese desarrollador en `abm/misTareas` muestra la imagen, no el
  círculo de color + iniciales

### Requirement: Avatar con foto de perfil en el panel de agendas del tablero
El evento `FORM_SCRIPTS` de `abm/misTareas`, al pintar cada agenda devuelta por
`PROC_GET_AGENDAS_TICKET_ADMIN` (nuevo campo de salida `FOTO_USUARIO`), SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL caer
a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío.

#### Scenario: Desarrollador de la agenda con foto de perfil cargada
- **WHEN** `PROC_GET_AGENDAS_TICKET_ADMIN` devuelve una agenda con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar de esa agenda en `abm/misTareas` muestra la imagen, no el círculo de color +
  iniciales

### Requirement: Avatar con foto de perfil en los mensajes de asignación
El evento `FORM_SCRIPTS` de `abm/misTareas`, al pintar cada mensaje devuelto por
`PROC_GET_MENSAJES_ASIGNACION` (nuevo campo de salida `FOTO_USUARIO`), SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL caer
a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío.

#### Scenario: Autor del mensaje de asignación con foto de perfil cargada
- **WHEN** `PROC_GET_MENSAJES_ASIGNACION` devuelve un mensaje con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar de ese mensaje en `abm/misTareas` muestra la imagen, no el círculo de color +
  iniciales

### Requirement: Avatar con foto de perfil en las tareas asociadas
El evento `FORM_SCRIPTS` de `abm/misTareas`, al pintar cada tarea asociada devuelta por
`PROC_GET_TAREAS_ASOCIADAS` (nuevo campo de salida `FOTO_USUARIO`), SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL caer
a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío.

#### Scenario: Responsable de la tarea asociada con foto de perfil cargada
- **WHEN** `PROC_GET_TAREAS_ASOCIADAS` devuelve una tarea con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar de esa tarea en `abm/misTareas` muestra la imagen, no el círculo de color +
  iniciales
