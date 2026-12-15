# icono-perfil-condicional-admin Specification

## Purpose

Evita mostrar el avatar/icono de perfil del desarrollador responsable en las cards del tablero
kanban de `abm/misTareas` cuando aporta ruido visual (todas las cards pertenecen a la misma
persona), mostrándolo únicamente cuando el tablero realmente mezcla tareas de varios
desarrolladores a la vez.

## Requirements

### Requirement: Icono de perfil oculto por defecto

La card de una tarea en el tablero (`construirTarea`) SHALL no mostrar el avatar/icono de perfil del
desarrollador responsable, salvo que se cumplan a la vez las dos condiciones del requirement
"Icono de perfil visible para admin viendo todos los desarrolladores".

#### Scenario: Usuario no administrador

- **WHEN** un usuario con `_usuario.ES_ADMIN !== 1` ve el tablero de `abm/misTareas`
- **THEN** ninguna card muestra el avatar/icono de perfil del desarrollador responsable, en ningún
  escenario

#### Scenario: Admin con un desarrollador puntual seleccionado

- **WHEN** un usuario administrador busca con `CONTROL_FORM_17042370` ("Desarrollador") apuntando a
  un desarrollador puntual (incluido el propio desarrollador logueado)
- **THEN** ninguna card del tablero muestra el avatar/icono de perfil del desarrollador responsable

### Requirement: Icono de perfil visible para admin viendo todos los desarrolladores

La card de una tarea en el tablero (`construirTarea`) SHALL mostrar el avatar/icono de perfil del
desarrollador responsable únicamente cuando `_usuario.ES_ADMIN === 1` Y la última búsqueda del
tablero se ejecutó con el filtro `CONTROL_FORM_17042370` ("Desarrollador") vacío (ver
`misTareas/filtro-desarrollador-admin`, requirement "Búsqueda de tareas por desarrollador
seleccionado"), trayendo tareas de todos los desarrolladores.

#### Scenario: Admin busca con el filtro de desarrollador vacío

- **WHEN** un usuario administrador deselecciona `CONTROL_FORM_17042370` y presiona "Buscar",
  trayendo tareas de todos los desarrolladores
- **THEN** cada card visible en el tablero muestra el avatar/icono de perfil del desarrollador
  responsable de esa tarea

#### Scenario: Admin cambia de "todos" a un desarrollador puntual

- **WHEN** un usuario administrador, luego de ver el tablero con el filtro de desarrollador vacío
  (icono visible), selecciona un desarrollador puntual en `CONTROL_FORM_17042370` y presiona
  "Buscar" de nuevo
- **THEN** el tablero se recarga y ninguna card muestra ya el avatar/icono de perfil
