## ADDED Requirements

### Requirement: Refresco del tablero al cerrar el detalle si hubo cambios
Mientras `#modal-detalle-tarea` está abierto, el sistema SHALL recordar si hubo al menos un
guardado exitoso de adjunto (`#modal-adjuntar-archivos-tarea`, `#BUTTON_ENVIAR` →
`SET_ARCHIVO_ASIGNACION`), de edición de descripción (`#modal-editar-desc`) o de derivación
(`#modal-derivar`) durante esa visita. Al cerrar `#modal-detalle-tarea`, SHALL ejecutar
`recargarTareas()` (repintando `.kanban-list`/`GRID_ARCHIVADOS` con los datos vigentes) únicamente
si hubo al menos uno de esos guardados exitosos; si no hubo ninguno, SHALL cerrar el modal sin
repintar el tablero. Decisión tomada en vivo durante la implementación (reemplaza el refresco
inmediato por guardado individual planteado originalmente en design.md): evita repintar el tablero
mientras el usuario sigue trabajando dentro del detalle, moviendo el único punto de refresco al
momento en que termina esa visita.

`#modal-agenda-tarea` queda explícitamente fuera de este requirement: carga un iframe hacia otro
formulario (`agendaEventoTickets`) y no hay forma de que `abm/misTareas` sepa si ahí adentro se
guardó algo — decisión tomada en vivo, no cubierta por este change.

#### Scenario: Cerrar el detalle tras agregar un adjunto refresca el tablero
- **WHEN** el usuario presiona `#BUTTON_ENVIAR` en `#modal-adjuntar-archivos-tarea`, el envío de
  adjuntos termina exitosamente, y luego cierra `#modal-detalle-tarea`
- **THEN** al cerrarse el detalle se ejecuta `recargarTareas()` y el tablero queda repintado con los
  datos vigentes en la base, sin necesidad de recargar la página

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
  edición de descripción o derivación durante esa visita
- **THEN** el sistema NO ejecuta `recargarTareas()` al cerrar

#### Scenario: Un guardado fallido no cuenta como cambio
- **WHEN** el guardado de un adjunto, de una edición de descripción o de una derivación falla
  (error del webservice)
- **THEN** ese intento fallido no queda registrado como cambio, y si fue el único intento de la
  visita, cerrar `#modal-detalle-tarea` NO dispara `recargarTareas()`
