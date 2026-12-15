## Purpose

Lleva a `abm/detalleTicket` (vista del cliente) un panel "Agenda / planificación" equivalente al
que ya existe en `abm/detalleTicketInterno`, acotado a las agendas del ticket que no están ligadas
a ninguna tarea de desarrollo JK3, para que el cliente vea su propia agenda sin exponer la
planificación interna del equipo de desarrollo.

## ADDED Requirements

### Requirement: Panel de agenda filtrado por ausencia de tarea JK3
En `abm/detalleTicket`, SHALL existir un panel "Agenda / planificación" con la misma estructura
visual que `card-agenda` de `abm/detalleTicketInterno` (encabezado con icono, contador de agendas,
lista desplazable), que SHALL listar y contar únicamente las agendas del ticket actual cuyo
`COD_ASIGNACION_JK3` es nulo.

#### Scenario: Ticket con agendas sin tarea de desarrollo asociada
- **WHEN** se abre `abm/detalleTicket` para un ticket con agendas cuyo `COD_ASIGNACION_JK3` es nulo
- **THEN** el panel "Agenda / planificación" de `detalleTicket` lista esas agendas y su contador
  refleja esa cantidad

#### Scenario: Agendas ligadas a tarea JK3 no se muestran al cliente
- **WHEN** el ticket tiene agendas con `COD_ASIGNACION_JK3` cargado (ligadas a una tarea de
  desarrollo interna)
- **THEN** el panel "Agenda / planificación" de `detalleTicket` NO las incluye en su listado ni en
  su contador

#### Scenario: Ticket sin agendas propias
- **WHEN** el ticket no tiene ninguna agenda con `COD_ASIGNACION_JK3` nulo
- **THEN** el panel "Agenda / planificación" de `detalleTicket` muestra el estado vacío con el
  contador en 0

### Requirement: Eventos internos no se muestran al cliente
En `abm/detalleTicket`, el panel "Agenda / planificación" SHALL excluir los eventos marcados como
internos (`EVENTOS.INTERNO = 1`) de su listado y de su contador, aunque no estén ligados a ninguna
tarea de desarrollo JK3 (`COD_ASIGNACION_JK3` nulo).

> Nota: no estaba contemplado en la propuesta original. Se agregó a pedido explícito del
> desarrollador durante la implementación.

#### Scenario: Evento interno sin tarea JK3 asociada
- **WHEN** el ticket tiene una agenda con `COD_ASIGNACION_JK3` nulo pero `INTERNO = 1`
- **THEN** el panel "Agenda / planificación" de `detalleTicket` NO la incluye en su listado ni en
  su contador

#### Scenario: Evento no interno sin tarea JK3 asociada
- **WHEN** el ticket tiene una agenda con `COD_ASIGNACION_JK3` nulo e `INTERNO` en 0 o nulo
- **THEN** el panel "Agenda / planificación" de `detalleTicket` la incluye normalmente en su
  listado y en su contador
