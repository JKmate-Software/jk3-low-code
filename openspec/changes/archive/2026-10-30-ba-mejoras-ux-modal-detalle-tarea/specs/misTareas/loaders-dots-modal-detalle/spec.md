## Purpose

Unifica el indicador de carga de todos los componentes del modal de detalle de tarea con el
patrón de "dots" ya usado en el dashboard principal y en `misTicketsInterno`.

## ADDED Requirements

### Requirement: Loader de dots en todos los componentes del modal

Todos los componentes del modal `#modal-detalle-tarea` que hoy muestran un spinner mientras cargan
datos (descripción/adjuntos del ticket, chat/`#contenedor-mensajes`, Planificación/
`#contenedor-historial`, Agenda/`#agenda-lista`, "Otras tareas del ticket"/`#lista-pendientes`)
SHALL reemplazar ese spinner por el mismo indicador de "dots" de carga usado en el dashboard
principal y en `misTicketsInterno`.

#### Scenario: Cargar el detalle de una tarea
- **WHEN** se abre `#modal-detalle-tarea` y alguno de sus componentes está esperando la respuesta
  de su webservice
- **THEN** ese componente muestra el loader de "dots" estándar de la plataforma, no el spinner
  anterior
