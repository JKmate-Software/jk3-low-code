# estado-accion-panel-informacion Specification

## Purpose

Define que el panel "Información" de `abm/detalleTicketInterno` muestre, en el renglón de estado,
tanto el estado del ticket como la acción/resultado vigente asociado, en una sola fila.

## Requirements

### Requirement: El renglón de estado muestra el par Estado - Acción
En `abm/detalleTicketInterno`, en el panel "Información" (control `CONTROL_FORM_1704235`), el
renglón que hoy solo muestra el estado del ticket (`#estado-ticket`) SHALL mostrar también la
acción/resultado vigente del ticket (`RESULTADOS_RECLAMOS.DESCRIPCION` del resultado vigente), como
dos pares label + valor en la misma fila — "Estado: " junto al badge de estado a la izquierda y
"Accion: " junto al texto de la acción a la derecha —, sin agregar ningún renglón nuevo a la card y
sin alterar el resto de los renglones del panel (Prioridad, Tipo sistema, Asignado a, Creado, Último
cambio).

#### Scenario: El ticket tiene un estado y una acción vigente
- **WHEN** se carga el detalle de un ticket cuyo resultado vigente es "Resuelto" (estado) con acción
  "Se corrigió el cálculo del SP"
- **THEN** el renglón muestra "Estado: " junto al badge coloreado de estado (sin cambios respecto al
  comportamiento actual) a la izquierda, y "Accion: Se corrigió el cálculo del SP" a la derecha

#### Scenario: El coloreado del badge de estado no se rompe
- **WHEN** se carga el detalle de un ticket
- **THEN** el badge `#estado-ticket` sigue coloreándose según el valor exacto de `ESTADO` (función
  compartida `aplicarBadgeEstado`), sin recibir el texto combinado "Estado - Acción"

### Requirement: PROC_GET_INFO_TICKET_PORTAL expone el resultado vigente como texto
`PROC_GET_INFO_TICKET_PORTAL` SHALL devolver una columna de salida nueva `RESULTADO VARCHAR(100)`
con la descripción (`RESULTADOS_RECLAMOS.DESCRIPCION`) del resultado vigente del ticket, sin
modificar ninguna columna de salida existente.

#### Scenario: Columnas existentes no cambian para otros consumidores
- **WHEN** `abm/detalleTicket`, `abm/agendaEvento`, `abm/agendaEventoTickets`,
  `abm/agendaEventoTicketsErr`, `abm/emisioncomprobantev2` o `abm/pruebaAdjuntos` invocan
  `PROC_GET_INFO_TICKET_PORTAL`
- **THEN** reciben las mismas columnas que antes de este change, más la columna nueva `RESULTADO`,
  que pueden ignorar sin impacto
