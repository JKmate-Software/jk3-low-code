## Purpose

Mantiene el tablero de tareas de la vista `170421183-misTareas` actualizado sin que el usuario tenga
que recargar la página, tanto por acción manual (botón) como por un polling periódico automático.

## ADDED Requirements

### Requirement: Botón de refresco manual del tablero de tareas
La vista de tareas SHALL exponer un control de tipo botón, con el label "Refrescar", que al hacer
click vuelve a ejecutar la función `recargarTareas()` ya existente (la misma que hoy corre en
`onLoad` y tras cada alta/edición de tarea), repintando el tablero kanban (`.kanban-list`) con el
resultado del webservice `GET_ASIGNACION_DESARROLLADORES`.

#### Scenario: Click en el botón Refrescar actualiza el tablero
- **WHEN** el usuario hace click en el botón "Refrescar"
- **THEN** se ejecuta `recargarTareas()`, se vuelve a invocar `GET_ASIGNACION_DESARROLLADORES` y el
  tablero (`.kanban-list`, `GRID_ARCHIVADOS`) queda repintado con los datos vigentes en la base

### Requirement: Refresco automático periódico del tablero de tareas
La vista de tareas SHALL disparar automáticamente, cada 5 minutos (300000 ms) y sin intervención del
usuario, la misma función `recargarTareas()` usada por el botón manual, reutilizando el webservice
`GET_ASIGNACION_DESARROLLADORES` sin duplicar lógica de consulta.

#### Scenario: Pasan 5 minutos sin interacción del usuario
- **WHEN** transcurren 300000 ms desde que se cargó la vista (o desde el último refresco automático)
  sin que el usuario haya interactuado
- **THEN** se ejecuta `recargarTareas()` automáticamente y el tablero se actualiza con los datos
  vigentes en la base

#### Scenario: El timer no sigue corriendo fuera de la vista
- **WHEN** el usuario navega fuera de la vista de tareas (`onUnload` del formulario
  `170421183-misTareas`)
- **THEN** el intervalo de refresco automático se detiene (`clearInterval`) y no dispara más llamadas
  a `GET_ASIGNACION_DESARROLLADORES` en segundo plano

### Requirement: El refresco automático no interrumpe una fila en edición
Si el usuario está editando una tarea (modal de alta/edición de tarea abierto, ej.
`#modal-agregar-tarea` visible) en el momento en que correspondería disparar el refresco automático,
el sistema SHALL posponer ese ciclo de refresco en lugar de repintar el tablero y perder el estado de
edición en curso.

#### Scenario: El refresco automático llega con un modal de edición abierto
- **WHEN** se cumplen los 300000 ms del polling y el modal de alta/edición de tarea está visible
- **THEN** el ciclo de refresco automático se omite (no se repinta el tablero ni se pierde lo que el
  usuario estaba completando), y el polling continúa evaluando el próximo ciclo normalmente
