# agenda_evento_tickets/ticket-asociado-evento Specification

## Purpose

Muestra en el calendario y en la modal de evento el ticket (`EVENTOS.COD_RECLAMO`) asociado a un
evento, con un botón de detalle habilitado solo para la vista de coordinación.

## Requirements

### Requirement: El calendario antepone el número de ticket al título del evento
En `pintarEventos()` (evento `FORM_SCRIPTS` de `abm/agendaEventoTickets`), para un evento con
`EVENTOS.COD_RECLAMO` no nulo (expuesto como columna de salida por `PROC_GET_EVTOS_X_USUARIO` en
vista coordinación y `PROC_GET_EVTOS_X_USU_CLIENTE` en vista cliente) el calendario SHALL anteponer
el número de ticket al título del evento de FullCalendar, tanto en la vista de coordinación como en
la vista cliente. Un evento sin `COD_RECLAMO` SHALL mostrarse sin ningún prefijo, igual que antes de
este cambio.

#### Scenario: Evento con ticket asociado
- **WHEN** `pintarEventos()` arma el evento de FullCalendar y `evento.COD_RECLAMO` no es nulo
- **THEN** el `title` del evento empieza con `'#' + COD_RECLAMO + ' - '`, seguido del texto del
  evento (`NOMBRE_EVENTO`, con el nombre de agenda como prefijo si corresponde)

#### Scenario: Evento sin ticket asociado
- **WHEN** `pintarEventos()` arma el evento de FullCalendar y `evento.COD_RECLAMO` es nulo
- **THEN** el `title` del evento se arma igual que antes de este cambio, sin ningún prefijo de ticket

### Requirement: La modal de evento muestra el ticket y su cliente cuando hay ticket asociado
Para un evento con `COD_RECLAMO` no nulo, la modal `#modalNuevoEvento` (HTML del control
`CONTROL_CALENDARIO_MODAL`) SHALL mostrar la fila `#filaTicketAsociado`, con los campos de solo
lectura `#txtNroTicket` (número de ticket), `#txtClienteTicket` (cliente del ticket, columna
`CLIENTE_RECLAMO` resuelta vía `RECLAMOS`/`CLIENTES`) y `#txtContactoTicket` (persona a contactar,
columna `CONTACTO` de `PROC_GET_INFO_TICKET_PORTAL`). Estos campos SHALL mostrarse tanto en la vista
de coordinación como en la vista cliente. `abrirModalEditarEvento` SHALL invocar
`PROC_GET_INFO_TICKET_PORTAL` con `P_COD_RECLAMO = codReclamo` para resolver `#txtContactoTicket`; si
la respuesta viene vacía, `#txtContactoTicket` SHALL mostrarse vacío sin romper la apertura de la
modal.

#### Scenario: Coordinador abre un evento con ticket asociado
- **WHEN** un usuario `DE_CREAR = 1` hace click en un evento con `COD_RECLAMO` no nulo y
  `abrirModalEditarEvento` llama a `mostrarTicketAsociado(codReclamo, clienteReclamo)`
- **THEN** `#filaTicketAsociado` queda visible, con `#txtNroTicket` = número de ticket,
  `#txtClienteTicket` = cliente asociado y `#txtContactoTicket` = `CONTACTO` devuelto por
  `PROC_GET_INFO_TICKET_PORTAL` para ese `COD_RECLAMO`

#### Scenario: Cliente abre un evento con ticket asociado
- **WHEN** un usuario vinculado a `CLIENTES_USUARIOS` hace click en un evento con `COD_RECLAMO` no
  nulo, en modo solo lectura (`data-readonly="1"`), y `abrirModalEditarEvento` llama a
  `mostrarTicketAsociado(codReclamo, clienteReclamo)`
- **THEN** `#filaTicketAsociado` queda visible, con `#txtNroTicket`, `#txtClienteTicket` y
  `#txtContactoTicket` completos

#### Scenario: El ticket asociado no tiene contacto cargado
- **WHEN** `abrirModalEditarEvento` invoca `PROC_GET_INFO_TICKET_PORTAL` para el `COD_RECLAMO` del
  evento y la respuesta no trae `CONTACTO` (vacío o nulo)
- **THEN** `#filaTicketAsociado` y el resto de sus campos se muestran igual, con `#txtContactoTicket`
  vacío, sin error ni bloqueo de la modal

### Requirement: La modal de evento oculta los campos de ticket cuando no hay ticket asociado
Para un evento con `COD_RECLAMO` nulo (incluyendo un alta nueva vía `abrirModalNuevoEvento`, que
siempre llama a `mostrarTicketAsociado(null, null)`), la modal SHALL ocultar por completo
`#filaTicketAsociado` (y por lo tanto `#txtNroTicket`/`#txtClienteTicket`).

#### Scenario: Evento sin ticket asociado
- **WHEN** se abre `#modalNuevoEvento` para un evento (o un alta nueva) cuyo `COD_RECLAMO` es nulo
- **THEN** `#filaTicketAsociado` permanece oculto (`display:none`)

### Requirement: El botón "Ver ticket" solo está disponible en la vista de coordinación
Cuando `mostrarTicketAsociado` muestra los campos de ticket (`COD_RECLAMO` no nulo), el botón
`#btnVerTicket` SHALL mostrarse únicamente cuando `_es_cliente` es `false` (usuario `DE_CREAR = 1`,
vista de coordinación). Para un usuario vinculado a `CLIENTES_USUARIOS` (`_es_cliente` `true`, vista
cliente), `#btnVerTicket` SHALL permanecer oculto.

#### Scenario: Coordinador ve el botón de detalle
- **WHEN** un usuario `DE_CREAR = 1` abre la modal de un evento con `COD_RECLAMO` no nulo
- **THEN** `#btnVerTicket` queda visible

#### Scenario: Cliente no ve el botón de detalle
- **WHEN** un usuario vinculado a `CLIENTES_USUARIOS` abre la modal de un evento con `COD_RECLAMO` no
  nulo
- **THEN** `#btnVerTicket` permanece oculto

#### Scenario: Coordinador hace click en el botón de detalle
- **WHEN** un usuario `DE_CREAR = 1` hace click en `#btnVerTicket`
- **THEN** se ejecuta `window.location.href = '/abm/detalleTicketInterno?nroTicket=' + codReclamo`,
  abriendo el detalle de ese reclamo
