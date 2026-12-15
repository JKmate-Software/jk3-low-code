## Purpose

Lleva a `abm/misTareas` un panel "Agenda / planificación" equivalente al que ya existe en
`abm/detalleTicketInterno`, pero acotado a las agendas vinculadas a la tarea de desarrollo JK3
abierta, para que el desarrollador vea su propia planificación sin mezclarla con la agenda general
del ticket.

## ADDED Requirements

### Requirement: Panel de agenda filtrado por tarea JK3
En `abm/misTareas`, el modal de detalle de tarea SHALL incluir un panel "Agenda / planificación"
con la misma estructura visual que `card-agenda` de `abm/detalleTicketInterno` (encabezado con
icono, contador de agendas, lista desplazable), que SHALL listar y contar únicamente las agendas
cuyo `COD_ASIGNACION_JK3` coincide con la tarea actualmente abierta (`COD_ASIGNACION`).

#### Scenario: Tarea con agendas propias
- **WHEN** se abre el modal de detalle de tarea en `abm/misTareas` y existen agendas con
  `COD_ASIGNACION_JK3` igual al `COD_ASIGNACION` de la tarea abierta
- **THEN** el panel "Agenda / planificación" de `misTareas` lista esas agendas y su contador
  refleja esa cantidad

#### Scenario: Agendas del ticket sin tarea asociada no se cuentan
- **WHEN** existen agendas asociadas al mismo ticket pero con `COD_ASIGNACION_JK3` nulo (no ligadas
  a ninguna tarea de desarrollo)
- **THEN** el panel "Agenda / planificación" de `misTareas` NO las incluye en su listado ni en su
  contador

#### Scenario: Tarea sin agendas propias
- **WHEN** no existen agendas con `COD_ASIGNACION_JK3` igual al de la tarea abierta
- **THEN** el panel "Agenda / planificación" de `misTareas` muestra el estado vacío con el
  contador en 0

### Requirement: El filtro no depende del ticket asociado a la tarea
El panel "Agenda / planificación" de `misTareas` SHALL filtrar únicamente por `COD_ASIGNACION_JK3`
de la tarea abierta, sin requerir ni depender de que la tarea tenga un ticket (`codReclamo`/
`COD_RECLAMO`) asociado -- una tarea de desarrollo JK3 puede agendarse sin estar ligada a ningún
ticket.

> Nota: no estaba contemplado en la propuesta original. Se detectó durante la implementación que
> el procedure compartido (`PROC_GET_AGENDAS_TICKET_ADMIN`) anclaba la query en `COD_RECLAMO` como
> condición obligatoria, lo que dejaba sin agenda a cualquier tarea sin ticket asociado. Corregido
> en un segundo `ALTER PROCEDURE` (ver `db-scripts/detalleTicketInterno/aplicados/`) que vuelve
> `COD_RECLAMO` y `COD_ASIGNACION_JK3` filtros independientes.

#### Scenario: Tarea sin ticket asociado pero con agendas propias
- **WHEN** se abre el modal de detalle de una tarea JK3 sin ticket asociado (`codReclamo` vacío) y
  existen agendas con `COD_ASIGNACION_JK3` igual al `COD_ASIGNACION` de esa tarea
- **THEN** el panel "Agenda / planificación" de `misTareas` lista esas agendas igual que si la
  tarea tuviera un ticket asociado

### Requirement: Botón "Agendar" dentro del panel de agenda
El botón "Agendar" (que abre `modal-agenda-tarea` con el iframe a `agendaEventoTickets`) SHALL estar
ubicado dentro del panel "Agenda / planificación", como pie del panel (mismo patrón que el botón
"Agendar ticket" en `card-agenda` de `abm/detalleTicketInterno`), en vez de en el panel "Acciones".

> Nota: en la propuesta original este botón no se mencionaba (ya existía en "Acciones", sin
> relación directa con el nuevo panel de agenda). Se reubicó a pedido explícito del desarrollador
> una vez creado el panel, por ser su ubicación funcionalmente más clara.

#### Scenario: Tarea en curso
- **WHEN** se abre el modal de detalle de una tarea cuyo estado no es "FINALIZADA", "FINALIZA
  DESARROLLO" ni "ARCHIVADO"
- **THEN** el botón "Agendar" es visible dentro del panel "Agenda / planificación" y al hacer click
  abre `modal-agenda-tarea`

#### Scenario: Tarea finalizada o archivada
- **WHEN** se abre el modal de detalle de una tarea cuyo estado es "FINALIZADA", "FINALIZA
  DESARROLLO" o "ARCHIVADO"
- **THEN** el botón "Agendar" dentro del panel "Agenda / planificación" queda oculto
