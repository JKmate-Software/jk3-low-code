# actualizacion-automatica-listado Specification

## Purpose

Mantiene el tablero de tareas de la vista `170421183-misTareas` actualizado sin que el usuario tenga
que recargar la página, tanto por acción manual (botón) como por un polling periódico automático.

## Requirements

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

### Requirement: Refresco del tablero al cerrar el detalle si hubo cambios
Mientras `#modal-detalle-tarea` está abierto, el sistema SHALL recordar si hubo al menos un
guardado exitoso de adjunto (`#modal-adjuntar-archivos-tarea`, `#BUTTON_ENVIAR` →
`SET_ARCHIVO_ASIGNACION`), una eliminación exitosa del adjunto portada (el primero del listado de
`GET_ARCHIVO_ASIGNACION`, mismo criterio de "primero" que usa `imagen-adjunta-kanban-card`), de
edición de descripción (`#modal-editar-desc`) o de derivación (`#modal-derivar`) durante esa visita.
Al cerrar `#modal-detalle-tarea`, SHALL ejecutar `recargarTareas()` (repintando
`.kanban-list`/`GRID_ARCHIVADOS` con los datos vigentes) únicamente si hubo al menos uno de esos
cambios; si no hubo ninguno, SHALL cerrar el modal sin repintar el tablero. Decisión tomada en vivo
durante la implementación (reemplaza el refresco inmediato por guardado individual planteado
originalmente en design.md): evita repintar el tablero mientras el usuario sigue trabajando dentro
del detalle, moviendo el único punto de refresco al momento en que termina esa visita.

Eliminar un adjunto que NO sea el primero del listado (no usado como portada) NO cuenta como cambio
para este requirement, salvo que el desarrollador determine en la implementación que es más simple
recargar siempre ante cualquier eliminación.

`#modal-agenda-tarea` queda explícitamente fuera de este requirement: carga un iframe hacia otro
formulario (`agendaEventoTickets`) y no hay forma de que `abm/misTareas` sepa si ahí adentro se
guardó algo — decisión tomada en vivo, no cubierta por este change.

#### Scenario: Cerrar el detalle tras agregar un adjunto refresca el tablero
- **WHEN** el usuario presiona `#BUTTON_ENVIAR` en `#modal-adjuntar-archivos-tarea`, el envío de
  adjuntos termina exitosamente, y luego cierra `#modal-detalle-tarea`
- **THEN** al cerrarse el detalle se ejecuta `recargarTareas()` y el tablero queda repintado con los
  datos vigentes en la base, sin necesidad de recargar la página

#### Scenario: Cerrar el detalle tras eliminar el adjunto portada refresca el tablero
- **WHEN** el usuario elimina exitosamente el adjunto que era el primero del listado de la tarea (el
  usado como portada de la kanban-card) y luego cierra `#modal-detalle-tarea`
- **THEN** al cerrarse el detalle se ejecuta `recargarTareas()` y la kanban-card de esa tarea queda
  repintada reflejando la portada actualizada (otro adjunto, o ninguno si no quedan)

#### Scenario: Cerrar el detalle tras editar la descripción refresca el tablero
- **WHEN** el usuario guarda exitosamente un cambio de descripción desde `#modal-editar-desc` y
  luego cierra `#modal-detalle-tarea`
- **THEN** al cerrarse el detalle se ejecuta `recargarTareas()` y el tablero queda repintado con los
  datos vigentes

#### Scenario: Cerrar el detalle tras derivar la tarea refresca el tablero
- **WHEN** el usuario confirma exitosamente derivar la tarea a otro desarrollador desde
  `#modal-derivar` y luego cierra `#modal-detalle-tarea`
- **THEN** al cerrarse el detalle se ejecuta `recargarTareas()` y el tablero queda repintado con los
  datos vigentes

#### Scenario: Cerrar el detalle sin cambios no dispara el refresco
- **WHEN** el usuario abre `#modal-detalle-tarea` y lo cierra sin haber guardado ningún adjunto,
  eliminado el adjunto portada, editado la descripción o derivado la tarea durante esa visita
- **THEN** el sistema NO ejecuta `recargarTareas()` al cerrar

#### Scenario: Un guardado fallido no cuenta como cambio
- **WHEN** el guardado de un adjunto, la eliminación del adjunto portada, una edición de descripción
  o una derivación falla (error del webservice)
- **THEN** ese intento fallido no queda registrado como cambio, y si fue el único intento de la
  visita, cerrar `#modal-detalle-tarea` NO dispara `recargarTareas()`
