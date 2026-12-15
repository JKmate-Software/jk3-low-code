## Purpose

Asegura que los paneles de Agenda y Planificación del modal de detalle de tarea muestren un
mensaje de lista vacía consistente con el resto de la plataforma, en vez de quedar en blanco.

## ADDED Requirements

### Requirement: Mensaje de lista vacía en Agenda

Cuando `#agenda-lista` (panel `panel-agenda-tarea`, alimentado por
`PROC_GET_AGENDAS_TICKET_ADMIN`) no tiene eventos para la tarea, el sistema SHALL mostrar el mismo
mensaje de "sin agendas" que ya usan `detalleTicket`/`detalleTicketInterno` para listas vacías, en
vez de dejar el contenedor vacío.

#### Scenario: Tarea sin eventos de agenda
- **WHEN** `PROC_GET_AGENDAS_TICKET_ADMIN` no devuelve filas para la tarea abierta
- **THEN** `#agenda-lista` muestra el mensaje estándar de "sin agendas"

### Requirement: Mensaje de lista vacía en Planificación

Cuando `#contenedor-historial` (dentro de `CONTROL_FORM_17042384`, alimentado por
`GET_HORARIOS_ASIGNACION`) no tiene horarios para la tarea, el sistema SHALL mostrar el mismo
mensaje de lista vacía que `detalleTicket`/`detalleTicketInterno`, en vez de dejar el contenedor
vacío.

#### Scenario: Tarea sin horarios registrados
- **WHEN** `GET_HORARIOS_ASIGNACION` no devuelve filas para la tarea abierta
- **THEN** `#contenedor-historial` muestra el mensaje estándar de lista vacía
