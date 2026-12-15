# agendaEventoTickets/soporte-eventos-tarea Specification

## Purpose

Permite que un evento de `EVENTOS` quede asociado a una tarea interna (`ASIGNACION_JK3`) en
vez de (o además de) un ticket, para que `abm/agendaEventoTickets` pueda agendar y mostrar
eventos de tarea con el mismo mecanismo ya usado para tickets.

## Requirements

### Requirement: Columna COD_ASIGNACION_JK3 en EVENTOS

La tabla `EVENTOS` SHALL tener una columna `COD_ASIGNACION_JK3` (nullable, FK a la tabla de
asignaciones que usa `abm/misTareas`), independiente y opcional en paralelo a `COD_RECLAMO`
(también nullable), de forma que un evento pueda tener `COD_RECLAMO` seteado,
`COD_ASIGNACION_JK3` seteado, o ninguno de los dos, pero no depender de que uno excluya al otro
a nivel de esquema.

#### Scenario: Evento sin ticket ni tarea sigue siendo válido
- **WHEN** se graba un evento sin `COD_RECLAMO` ni `COD_ASIGNACION_JK3`
- **THEN** el INSERT en `EVENTOS` se completa igual que antes de este cambio

### Requirement: PROC_GRABAR_EVENTO acepta COD_ASIGNACION_JK3 sin disparar lógica de ticket

`PROC_GRABAR_EVENTO` SHALL aceptar un parámetro de entrada `COD_ASIGNACION_JK3` opcional. Cuando
`COD_ASIGNACION_JK3` no es nulo, el procedure SHALL persistir ese valor en la fila de `EVENTOS`
creada y SHALL NO ejecutar la rama de lógica específica de tickets (lectura de macros
`TICKAGEND`/`CATMENTICK`, resolución de usuario destino del ticket, ni el INSERT en
`MENSAJES_CLIENTES`/`DET_RECLAMOS_CLIENTES`) que sí se ejecuta cuando `COD_RECLAMO` no es nulo.

#### Scenario: Grabar evento asociado a una tarea
- **WHEN** se llama a `PROC_GRABAR_EVENTO` con `COD_ASIGNACION_JK3` = una tarea válida y
  `COD_RECLAMO` nulo
- **THEN** se crea la fila en `EVENTOS` con `COD_ASIGNACION_JK3` seteado y `COD_RECLAMO` nulo, y
  no se genera ninguna fila nueva en `MENSAJES_CLIENTES` ni en `DET_RECLAMOS_CLIENTES`

#### Scenario: Grabar evento asociado a un ticket sigue sin cambios
- **WHEN** se llama a `PROC_GRABAR_EVENTO` con `COD_RECLAMO` = un ticket válido y
  `COD_ASIGNACION_JK3` nulo
- **THEN** el comportamiento es idéntico al existente antes de este cambio (valida el reclamo,
  lee las macros `TICKAGEND`/`CATMENTICK`, e inserta en `MENSAJES_CLIENTES`/`DET_RECLAMOS_CLIENTES`)

### Requirement: PROC_MODIFICAR_EVENTO acepta COD_ASIGNACION_JK3

`PROC_MODIFICAR_EVENTO` SHALL aceptar el mismo parámetro de entrada `COD_ASIGNACION_JK3` opcional
que `PROC_GRABAR_EVENTO`, persistiendo su valor al editar un evento existente, sin disparar la
lógica de tickets cuando el evento editado tiene `COD_ASIGNACION_JK3` seteado.

#### Scenario: Editar un evento de tarea existente
- **WHEN** se llama a `PROC_MODIFICAR_EVENTO` sobre un evento cuya fila en `EVENTOS` tiene
  `COD_ASIGNACION_JK3` seteado
- **THEN** el procedure actualiza la fila sin ejecutar la rama de lógica de tickets

### Requirement: PROC_GET_EVTOS_X_USUARIO expone COD_ASIGNACION_JK3

`PROC_GET_EVTOS_X_USUARIO` (el procedure que alimenta el calendario de
`abm/agendaEventoTickets`) SHALL incluir `COD_ASIGNACION_JK3` como campo de salida adicional, de
forma que el frontend pueda distinguir si un evento corresponde a un ticket, a una tarea, o a
ninguno de los dos.

#### Scenario: Un evento de tarea aparece con su identificador de tarea
- **WHEN** `PROC_GET_EVTOS_X_USUARIO` devuelve un evento cuya fila en `EVENTOS` tiene
  `COD_ASIGNACION_JK3` seteado
- **THEN** el registro de salida incluye ese `COD_ASIGNACION_JK3`

### Requirement: Calendario distingue eventos de ticket y de tarea en la misma vista

El calendario de `abm/agendaEventoTickets` (`eventos/170421186-FORM_SCRIPTS.js`,
`mapearEventos`) SHALL mostrar en la misma grilla/vista tanto eventos con `COD_RECLAMO` como
eventos con `COD_ASIGNACION_JK3`, diferenciando el título de cada evento según su origen (por
ejemplo, prefijo `#{COD_RECLAMO}` para ticket vs. un prefijo/identificador de tarea análogo
para `COD_ASIGNACION_JK3`), y guardando en `extendedProps` el dato necesario para resolver el
click-through correspondiente.

#### Scenario: Título de un evento de tarea en el calendario
- **WHEN** el calendario pinta un evento cuyo `COD_ASIGNACION_JK3` no es nulo y `COD_RECLAMO` es
  nulo
- **THEN** el título mostrado usa el identificador/prefijo de tarea en vez de `#{COD_RECLAMO}`

#### Scenario: Click en un evento de tarea abre el detalle de la tarea
- **WHEN** el usuario hace click en un evento del calendario cuyo `COD_ASIGNACION_JK3` no es nulo
- **THEN** se abre `abm/misTareas` posicionado en el detalle de esa tarea (en una pestaña o
  ventana nueva, igual que el comportamiento ya existente para `#btnVerTicket` con tickets), en
  vez de `abm/detalleTicketInterno`

### Requirement: agendaEventoTickets acepta un identificador de tarea por querystring

`abm/agendaEventoTickets` SHALL leer un parámetro de querystring para el identificador de tarea
(`nroTarea`, análogo a `nroTicket` para `codReclamo`), y cuando está presente SHALL precargar el
título/descripción del evento nuevo con datos de esa tarea (nombre/ID), en vez de con datos de
ticket.

#### Scenario: Apertura desde misTareas con identificador de tarea
- **WHEN** `abm/agendaEventoTickets` se carga con el parámetro de querystring `nroTarea` presente
- **THEN** el modal de evento nuevo precarga su título con el nombre/ID de esa tarea, y al grabar
  llama a `PROC_GRABAR_EVENTO` pasando `COD_ASIGNACION_JK3` con ese identificador
