# estado-vacio-agenda-planificacion-detalle Specification

## Purpose

Asegura que los paneles de Agenda y Planificación del modal de detalle de tarea muestren un
mensaje de lista vacía consistente con el resto de la plataforma, en vez de quedar en blanco.

## Requirements

### Requirement: Mensaje de lista vacía en Agenda (header, no body)

Cuando `#agenda-lista` (panel `panel-agenda-tarea`, alimentado por
`PROC_GET_AGENDAS_TICKET_ADMIN`) no tiene eventos para la tarea, el sistema SHALL mostrar el
mensaje "No hay agendas registradas." en el header del panel (span `#agenda-sin-info`, inyectado
en el slot `.ms-auto.pe-2` del `card-header`, igual que el patrón ya usado por "Otras tareas del
ticket" y por `detalleTicketInterno`), reemplazando ahí al badge `#agenda-contador`. El body
(`#agenda-lista`) permanece vacío. El botón "Agendar" (`#btn-ver-agenda`) SHALL seguir visible
aunque la lista esté vacía, y el borde inferior del header SHALL conservarse (a diferencia del
patrón de `detalleTicketInterno`, acá no se oculta ningún botón de acción al quedar vacío, por lo
que el header no pierde su separación visual con el contenido de abajo).

#### Scenario: Tarea sin eventos de agenda
- **WHEN** `PROC_GET_AGENDAS_TICKET_ADMIN` no devuelve filas para la tarea abierta
- **THEN** el header de "Agenda / planificación" muestra "No hay agendas registradas." en vez del
  badge `#agenda-contador`, `#agenda-lista` queda vacío, el botón "Agendar" sigue visible y el
  header conserva su borde inferior

### Requirement: Mensaje de lista vacía en Planificación

Cuando `#contenedor-historial` (dentro de `CONTROL_FORM_17042384`, alimentado por
`GET_HORARIOS_ASIGNACION`) no tiene horarios para la tarea, el sistema SHALL mostrar el mensaje
"No hay registros de horarios." dentro del propio contenedor, en vez de dejarlo vacío.

#### Scenario: Tarea sin horarios registrados
- **WHEN** `GET_HORARIOS_ASIGNACION` no devuelve filas para la tarea abierta
- **THEN** `#contenedor-historial` muestra el mensaje "No hay registros de horarios."
