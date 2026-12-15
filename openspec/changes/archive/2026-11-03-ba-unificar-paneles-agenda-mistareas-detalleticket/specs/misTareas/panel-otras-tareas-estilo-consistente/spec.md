## Purpose

Da al panel "Otras tareas del ticket" del modal de detalle de tarea de `abm/misTareas` el mismo
lenguaje visual que ya usan los paneles laterales de `abm/detalleTicketInterno`, para que ambas
pantallas se perciban como parte del mismo sistema al mostrar información relacionada de un ticket.

## ADDED Requirements

### Requirement: Encabezado con estilo e icono consistentes con detalleTicketInterno
En `abm/misTareas`, el panel `CONTROL_FORM_17042386` ("Otras tareas del ticket") del modal de
detalle de tarea SHALL usar la misma estructura de encabezado (clase `card-header-columna-derecha`,
tipografía y espaciado) que los paneles laterales de `abm/detalleTicketInterno` (ej.
`card-historial`), e SHALL incluir un icono propio en el encabezado, distinto de los ya usados por
otros paneles de esa columna.

#### Scenario: Encabezado del panel "Otras tareas del ticket"
- **WHEN** se abre el modal de detalle de tarea en `abm/misTareas` con `codReclamo` definido
- **THEN** el encabezado de `CONTROL_FORM_17042386` muestra un icono propio junto al título
  "Otras tareas del ticket", con el mismo estilo de borde/tipografía que el encabezado de
  `card-historial` en `abm/detalleTicketInterno`

### Requirement: Mensaje de estado vacío en el header, no en el body
Cuando `cargarPendientes()` no encuentra tareas asociadas (sin `codReclamo` o
`PROC_GET_TAREAS_ASOCIADAS` sin resultados), el mensaje "No hay otras tareas asociadas al ticket."
SHALL mostrarse en el header del panel (`span#otras-tareas-sin-info`, a la derecha junto al título),
igual que el patrón `sin-informacion-columna-derecha` de los paneles de `abm/detalleTicketInterno` /
`abm/detalleTicket` -- no renderizado dentro de `#lista-pendientes` en el body.

> Nota: la redacción original de esta capability (alinear el mensaje a la derecha **dentro** de
> `#lista-pendientes`) quedó reemplazada durante la implementación a pedido explícito del
> desarrollador, una vez que vio la inconsistencia con el resto de los paneles de la columna
> (header, no body).

#### Scenario: Tarea sin ticket asociado
- **WHEN** `cargarPendientes()` se ejecuta sin `codReclamo` definido
- **THEN** `#lista-pendientes` queda vacío y el header de `CONTROL_FORM_17042386` muestra
  "No hay otras tareas asociadas al ticket."

#### Scenario: Ticket sin otras tareas asociadas
- **WHEN** `PROC_GET_TAREAS_ASOCIADAS` devuelve cero resultados para el `codReclamo` actual
- **THEN** `#lista-pendientes` queda vacío y el header de `CONTROL_FORM_17042386` muestra
  "No hay otras tareas asociadas al ticket."

#### Scenario: Ticket con otras tareas asociadas
- **WHEN** `PROC_GET_TAREAS_ASOCIADAS` devuelve al menos un resultado para el `codReclamo` actual
- **THEN** el mensaje del header queda oculto y `#lista-pendientes` muestra las tareas
