# avatar-foto-perfil-mensajes Specification

> **Requisitos "selector de usuarios por color" y "tareas asociadas" -- NO APLICAN (auditado al
> implementar).** `PROC_GET_USUARIOS_COLOR_PERFIL` en `eventos/170421176-FORM_ONLOAD.js` solo se usa
> para resolver el color propio del usuario logueado (indicador "escribiendo" en vivo), sin
> renderizar ningún selector. Las tareas asociadas se pintan como grilla plana
> (`FuncionesGrillas.llenarGrilla("GRID_TAREAS", ...)`, columna `RESPONSABLE` de solo texto), sin
> avatar ni color. Confirmado con el desarrollador, ambos requisitos se descartan sin cambio de
> código asociado -- el chat de mensajes y el panel de agendas sí se implementaron.

## Purpose

Mostrar la foto de perfil real del usuario, en vez de solo color + iniciales, en el chat de
mensajes, el selector de usuarios por color, el panel de agendas y las tareas asociadas de
`abm/detalleTicketInterno`.

## Requirements

### Requirement: Avatar con foto de perfil en el chat de mensajes del ticket interno
Los eventos `FORM_ONLOAD`/`FORM_SCRIPTS` de `abm/detalleTicketInterno`, al pintar cada mensaje
devuelto por `PROC_GET_HITOS_TICKET_PORTAL` (nuevo campo de salida `FOTO_USUARIO`), SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL caer
a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío.

#### Scenario: Autor del mensaje con foto de perfil cargada
- **WHEN** `PROC_GET_HITOS_TICKET_PORTAL` devuelve un mensaje con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar de ese mensaje en el chat de `abm/detalleTicketInterno` muestra la imagen, no
  el círculo de color + iniciales

### Requirement: Avatar con foto de perfil en el selector de usuarios por color
El evento `FORM_ONLOAD` de `abm/detalleTicketInterno`, al pintar cada usuario devuelto por
`PROC_GET_USUARIOS_COLOR_PERFIL` (nuevo campo de salida `FOTO_USUARIO`), SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL caer
a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío.

#### Scenario: Usuario del selector con foto de perfil cargada
- **WHEN** `PROC_GET_USUARIOS_COLOR_PERFIL` devuelve un usuario con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar de ese usuario en el selector muestra la imagen, no el círculo de color +
  iniciales

### Requirement: Avatar con foto de perfil en el panel de agendas del ticket interno
El evento `FORM_SCRIPTS` de `abm/detalleTicketInterno`, al pintar cada agenda devuelta por
`PROC_GET_AGENDAS_TICKET_ADMIN` (nuevo campo de salida `FOTO_USUARIO`), SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL caer
a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío.

#### Scenario: Desarrollador de la agenda con foto de perfil cargada
- **WHEN** `PROC_GET_AGENDAS_TICKET_ADMIN` devuelve una agenda con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar de esa agenda en `abm/detalleTicketInterno` muestra la imagen, no el círculo
  de color + iniciales

### Requirement: Avatar con foto de perfil en las tareas asociadas al ticket
El evento `FORM_SCRIPTS` de `abm/detalleTicketInterno`, al pintar cada tarea asociada devuelta por
`PROC_GET_TAREAS_ASOCIADAS` (nuevo campo de salida `FOTO_USUARIO`), SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL caer
a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío.

#### Scenario: Responsable de la tarea asociada con foto de perfil cargada
- **WHEN** `PROC_GET_TAREAS_ASOCIADAS` devuelve una tarea con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar de esa tarea en `abm/detalleTicketInterno` muestra la imagen, no el círculo de
  color + iniciales
