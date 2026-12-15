# nombre-alias-planificacion-detalle Specification

## Purpose

Unifica cómo se muestra el nombre real del desarrollador en todos los paneles del modal de detalle
de tarea (Planificación, chat, "Otras tareas del ticket", Agenda), con fallback a alias cuando no
hay nombre cargado.

## Requirements

### Requirement: Nombre real con fallback a alias en Planificación

El procedure `GET_HORARIOS_ASIGNACION` SHALL devolver el nombre del usuario responsable de cada
horario (campo `ALIAS_USUARIO`) aplicando `COALESCE(USUARIOS.NOMBRE, USUARIOS.ALIAS)` sobre la
tabla `USUARIOS` (unida por `COD_DESARROLLADOR`), en vez de devolver solo `USUARIOS.ALIAS`. El
panel de Planificación (`#contenedor-historial`, dentro de `CONTROL_FORM_17042384`) SHALL mostrar
ese valor.

#### Scenario: Usuario con nombre cargado
- **WHEN** el panel de Planificación muestra un registro de horario cuyo usuario tiene `NOMBRE` no
  vacío en `USUARIOS`
- **THEN** se muestra el `NOMBRE`, no el `ALIAS`

#### Scenario: Usuario sin nombre cargado
- **WHEN** el panel de Planificación muestra un registro de horario cuyo usuario tiene `NOMBRE`
  vacío/null en `USUARIOS`
- **THEN** se muestra el `ALIAS` como fallback

### Requirement: Nombre real con fallback a alias en chat y "Otras tareas del ticket"

`PROC_GET_MENSAJES_ASIGNACION` (campo `DESARROLLADOR`) y `PROC_GET_TAREAS_ASOCIADAS` (campo
`RESPONSABLE`) ya aplicaban `COALESCE(NOMBRE, ALIAS)`, pero sobre la tabla `DESARROLLADORES`, donde
`NOMBRE` en realidad guarda el login/username (ej. `"BAUTISTAR"`), no el nombre real de la persona
— a diferencia de `USUARIOS.NOMBRE`, que sí guarda el nombre real (ej. `"Bautista Rodriguez"`).
Ambos procedures SHALL priorizar `COALESCE(USUARIOS.NOMBRE, USUARIOS.ALIAS)` (unida por
`COD_DESARROLLADOR`), cayendo a los valores de `DESARROLLADORES` solo si no existe fila en
`USUARIOS` para ese desarrollador. `COLOR_PERFIL_JK` y el resto de los campos de salida no se
modifican.

#### Scenario: Mensaje de chat de un usuario con nombre real cargado en USUARIOS
- **WHEN** `PROC_GET_MENSAJES_ASIGNACION` devuelve un mensaje de un desarrollador con fila en
  `USUARIOS` y `NOMBRE` no vacío
- **THEN** el campo `DESARROLLADOR` trae el nombre real, no el login

#### Scenario: Tarea asociada de un responsable con nombre real cargado en USUARIOS
- **WHEN** `PROC_GET_TAREAS_ASOCIADAS` devuelve una tarea cuyo responsable tiene fila en `USUARIOS`
  y `NOMBRE` no vacío
- **THEN** el campo `RESPONSABLE` trae el nombre real, no el login

### Requirement: Nombre real con fallback a alias en kanban, filtro "para todos" y panel de detalle

`GET_ASIGNACION_DESARROLLADORES` SHALL priorizar `COALESCE(USUARIOS.NOMBRE, USUARIOS.ALIAS)` (vía
subconsulta escalar por `COD_DESARROLLADOR`, con criterio estable para elegir una fila cuando el
`COD_DESARROLLADOR` tiene más de una en `USUARIOS`) al armar los 4 campos `DESARROLLADOR_RESP`,
`DESARROLLADOR_ACTUAL`, `DESARROLLADOR_CREA` y `DESARROLLADOR_MOD`, cayendo a
`DESARROLLADORES.NOMBRE`/`DESARROLLADORES.ALIAS` solo si no hay ninguna fila en `USUARIOS` asociada
a ese `COD_DESARROLLADOR`. El tablero kanban, el filtro "para todos" y el panel de detalle de tarea
de `misTareas` SHALL mostrar esos valores sin transformación adicional.

#### Scenario: Responsable con nombre real cargado en USUARIOS
- **WHEN** `GET_ASIGNACION_DESARROLLADORES` devuelve una tarea cuyo `COD_DESARROLLADOR_RESP` tiene
  al menos una fila en `USUARIOS` con `NOMBRE` no vacío
- **THEN** el campo `DESARROLLADOR_RESP` trae ese nombre real, no el username de `DESARROLLADORES`

#### Scenario: Desarrollador actual, creador o modificador con nombre real cargado
- **WHEN** `GET_ASIGNACION_DESARROLLADORES` devuelve una tarea cuyo desarrollador actual, creador o
  modificador tiene al menos una fila en `USUARIOS` con `NOMBRE` no vacío
- **THEN** los campos `DESARROLLADOR_ACTUAL`, `DESARROLLADOR_CREA` y `DESARROLLADOR_MOD`
  respectivamente traen ese nombre real, no el username de `DESARROLLADORES`

#### Scenario: Ningún registro en USUARIOS para ese COD_DESARROLLADOR
- **WHEN** un `COD_DESARROLLADOR` referenciado en cualquiera de los 4 campos no tiene ninguna fila
  asociada en `USUARIOS`
- **THEN** el campo correspondiente cae a `COALESCE(DESARROLLADORES.NOMBRE, DESARROLLADORES.ALIAS)`,
  nunca queda vacío

### Requirement: Consistencia con Agenda

El panel de Agenda (`PROC_GET_AGENDAS_TICKET_ADMIN`, campo `USUARIO_AGENDA`) ya unía `USUARIOS`
correctamente y no requiere cambios; sirve como referencia del comportamiento esperado para el
resto de los paneles.

#### Scenario: Comparar Agenda contra Planificación/chat/otras tareas
- **WHEN** se abre el detalle de una tarea con el mismo usuario presente en Agenda, Planificación,
  chat y "Otras tareas del ticket"
- **THEN** los cuatro paneles muestran el mismo nombre real (o el mismo alias como fallback, si no
  hay nombre), sin ninguno mostrando el login/username de `DESARROLLADORES`
