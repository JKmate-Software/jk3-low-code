# loaders-dots-modal-detalle Specification

## Purpose

Unifica el indicador de carga de todos los componentes del modal de detalle de tarea con el
patrón de "dots" ya definido en la plantilla compartida del módulo de tickets (clase
`.loader-carga-primary`, `Plantillas/Portal de Tickets/plantilla.css`), ya usado por
`detalleTicketInterno`.

## Requirements

### Requirement: Loader de dots en todos los componentes del modal

Todos los componentes del modal `#modal-detalle-tarea` que muestran datos cargados vía webservice
(descripción/adjuntos del ticket vía `GET_ARCHIVO_ASIGNACION`, chat/`#contenedor-mensajes` vía
`PROC_GET_MENSAJES_ASIGNACION`, Planificación/`#contenedor-historial` vía
`GET_HORARIOS_ASIGNACION`, Agenda/`#agenda-lista` vía `PROC_GET_AGENDAS_TICKET_ADMIN`, "Otras
tareas del ticket"/`#lista-pendientes` vía `PROC_GET_TAREAS_ASOCIADAS`) SHALL mostrar el loader
`.loader-carga-primary` (centrado con `d-flex justify-content-center`, no con `text-align`, que no
centra un `<div>` de nivel bloque) solo si la respuesta del webservice demora más de 500ms. Si la
respuesta llega antes de ese umbral, el loader NO SHALL llegar a pintarse en ningún momento. Una vez
mostrado (porque se superó el umbral), se oculta normalmente al llegar la respuesta.

#### Scenario: Cargar el detalle de una tarea
- **WHEN** se abre `#modal-detalle-tarea` y alguno de sus componentes sigue esperando la respuesta de
  su webservice pasados 500ms desde que inició la carga
- **THEN** ese componente muestra el loader `.loader-carga-primary` centrado horizontalmente, y lo
  oculta normalmente apenas llega la respuesta del webservice

#### Scenario: Cargar el detalle de una tarea con latencia por debajo del umbral
- **WHEN** se abre `#modal-detalle-tarea` y alguno de sus componentes recibe la respuesta de su
  webservice antes de que transcurran 500ms desde que inició la carga
- **THEN** ese componente nunca llega a mostrar el loader `.loader-carga-primary`, ni siquiera por un
  frame
