# fila-ticket-clickeable-detalle Specification

## Purpose

Permite, desde la modal "Datos de la tarea" de `abm/misTareas`, navegar directamente al ticket de
soporte asociado a la tarea sin tener que buscarlo manualmente en otro formulario.

## Requirements

### Requirement: Fila "Ticket" siempre visible, con "-" sin ticket asociado
El panel "Datos de la tarea" de la modal de detalle de tarea (HTMLBOX `CONTROL_FORM_17042391`)
SHALL mostrar siempre una fila con etiqueta "Ticket" (a diferencia de `fila-etiqueta-ticket`, que
sí se oculta por completo sin datos). Cuando la tarea abierta tiene `NRO_TICKET` cargado (no
`null`/vacío), la fila SHALL mostrar ese número en un botón (`btn btn-primary btn-sm`) clickeable,
con un ícono de "entrar" (`icon-corner-down-right`) a la izquierda del número.
Cuando la tarea no tiene ticket asociado, la fila SHALL mostrar texto plano "-" (sin botón), mismo
criterio que el resto de las filas del panel (`desarrollador-ticket`, `responsable-ticket`, etc.)
cuando no tienen dato.

#### Scenario: Tarea con ticket asociado
- **WHEN** se abre la modal de detalle de una tarea cuyo `NRO_TICKET` no es nulo
- **THEN** el panel "Datos de la tarea" muestra la fila "Ticket" con un botón con el número de
  ticket

#### Scenario: Tarea sin ticket asociado
- **WHEN** se abre la modal de detalle de una tarea cuyo `NRO_TICKET` es nulo
- **THEN** el panel "Datos de la tarea" muestra la fila "Ticket" con texto plano "-", sin botón

### Requirement: Navegación a detalleTicketInterno al hacer click
Cuando la fila "Ticket" tiene un `NRO_TICKET` cargado, el botón SHALL, al hacer click, redirigir al
formulario `detalleTicketInterno` pasando el `NRO_TICKET` de esa tarea como parámetro de apertura,
abriendo el detalle de ese ticket exacto. Sin `NRO_TICKET`, no existe botón ni ningún elemento
clickeable en la fila.

#### Scenario: Click en el botón de ticket
- **WHEN** el usuario hace click en el botón de la fila "Ticket" de una tarea con
  `NRO_TICKET` = 12345
- **THEN** el sistema redirige a `detalleTicketInterno` abriendo el detalle del ticket #12345
