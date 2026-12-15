## MODIFIED Requirements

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
