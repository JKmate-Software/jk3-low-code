# precarga-automatica-segun-origen Specification

## Purpose

Cuando se agenda un evento desde un ticket o desde una tarea en `abm/agendaEventoTickets`, precarga
automáticamente la Descripción del evento (caso ticket) y preselecciona la agenda/responsable del
evento según el origen, para que el usuario no tenga que completar a mano datos que el sistema ya
conoce.

## Requirements

### Requirement: Descripción autocompletada con el pedido del ticket

Al abrir `abm/agendaEventoTickets` con el parámetro de querystring `nroTicket` presente, el campo
`#txtDescripcion` del modal de nuevo evento (`abrirModalNuevoEvento`) SHALL precargarse con
`PEDIDO_NORMALIZADO`, obtenido de la llamada a `PROC_GET_INFO_TICKET_PORTAL` que ya se ejecuta en
`iniciarAgendaEventoTickets` (evento `FORM_SCRIPTS`) al cargar la página. Si `PEDIDO_NORMALIZADO`
viene nulo o vacío, SHALL en cambio precargarse con el `TEXTO_HITO` del primer hito del chat del
ticket cuya autoría es el cliente (`ES_MENSAJE_CLIENTE = 1`), obtenido de
`PROC_GET_HITOS_TICKET_PORTAL(P_COD_RECLAMO = nroTicket, P_SOLO_VISIBLE_CLIENTE = 0)` y tomando la
fila con menor `FECHA_ORDEN`/`FECHA_HORA` (la más antigua) entre las que cumplen esa condición.

#### Scenario: Ticket con pedido normalizado disponible
- **WHEN** el usuario abre `abm/agendaEventoTickets?nroTicket={codReclamo}` y
  `PROC_GET_INFO_TICKET_PORTAL` devuelve `PEDIDO_NORMALIZADO` no vacío para ese `codReclamo`
- **THEN** al abrirse el modal de nuevo evento, `#txtDescripcion` aparece precargado con ese valor,
  pudiendo el usuario editarlo antes de grabar, sin llamar a `PROC_GET_HITOS_TICKET_PORTAL` para
  esto

#### Scenario: Ticket sin pedido normalizado pero con mensaje de cliente en el chat
- **WHEN** el usuario abre `abm/agendaEventoTickets?nroTicket={codReclamo}`,
  `PROC_GET_INFO_TICKET_PORTAL` devuelve `PEDIDO_NORMALIZADO` nulo o vacío para ese `codReclamo`, y
  `PROC_GET_HITOS_TICKET_PORTAL` devuelve al menos un hito con `ES_MENSAJE_CLIENTE = 1`
- **THEN** al abrirse el modal de nuevo evento, `#txtDescripcion` aparece precargado con el
  `TEXTO_HITO` del hito con `ES_MENSAJE_CLIENTE = 1` más antiguo (el mensaje de creación del
  ticket), pudiendo el usuario editarlo antes de grabar

#### Scenario: Ticket sin pedido normalizado
- **WHEN** el usuario abre `abm/agendaEventoTickets?nroTicket={codReclamo}`,
  `PROC_GET_INFO_TICKET_PORTAL` devuelve `PEDIDO_NORMALIZADO` nulo o vacío, y
  `PROC_GET_HITOS_TICKET_PORTAL` no devuelve ningún hito con `ES_MENSAJE_CLIENTE = 1` (caso borde)
- **THEN** `#txtDescripcion` queda vacío, sin error

### Requirement: GET_ASIGNACION_DESARROLLADORES expone COD_USUARIO del desarrollador

`GET_ASIGNACION_DESARROLLADORES` SHALL incluir un campo de salida adicional `COD_USUARIO`, resuelto
con un LEFT JOIN a `USUARIOS` por `USUARIOS.COD_DESARROLLADOR = ASIGNACION_JK3.COD_DESARROLLADOR`
(el único vínculo existente entre ambas tablas), nulo cuando ningún usuario tiene ese
`COD_DESARROLLADOR` asociado.

#### Scenario: Desarrollador con usuario vinculado
- **WHEN** `GET_ASIGNACION_DESARROLLADORES` devuelve una fila cuyo `COD_DESARROLLADOR` coincide con
  el `COD_DESARROLLADOR` de un registro de `USUARIOS`
- **THEN** esa fila incluye el `COD_USUARIO` de ese registro

#### Scenario: Desarrollador sin usuario vinculado
- **WHEN** ningún registro de `USUARIOS` tiene el `COD_DESARROLLADOR` de la fila devuelta
- **THEN** esa fila incluye `COD_USUARIO` nulo, sin que el procedure falle ni devuelva menos filas

### Requirement: Panel de agendas preseleccionado con el responsable/desarrollador del origen

Al abrir `abm/agendaEventoTickets` con `nroTicket` o `nroTarea` presente, si se resuelve un
`COD_USUARIO` candidato (responsable del ticket o desarrollador de la tarea, mismas reglas que
`#ddlAgendaPrincipal`) y existe una agenda de ese usuario en `PROC_GET_AGENDA_EVENT_DE_CREAR`, el
panel `#panelAgendas` (la grilla `GRIDAGENDAS` que determina qué calendario se muestra por defecto)
SHALL seleccionar esa agenda en lugar de la agenda propia del usuario logueado, y el calendario
principal SHALL mostrar los eventos de esa agenda. Si no hay `COD_USUARIO` candidato, o no tiene
agenda propia, se mantiene el comportamiento existente (selección de la agenda propia del usuario
logueado, si la tiene).

`#ddlAgendaPrincipal` (el select de agenda principal del modal de nuevo evento) no tiene lógica de
precarga propia por origen: sigue leyendo `window._cod_agenda_seleccionada` tal como ya lo hacía
antes de este change (`abrirModalNuevoEvento` sin modificar en este punto) -- como ese valor ahora
queda seteado según este Requirement en vez de siempre la agenda propia, el modal termina
preseleccionado con el responsable/desarrollador como efecto, sin necesitar ningún cómputo adicional
en el momento de abrir el modal.

#### Scenario: Ticket con responsable que tiene agenda propia
- **WHEN** el ticket abierto tiene `COD_USUARIO_ASIGNADO` no nulo y ese usuario tiene una agenda en
  `PROC_GET_AGENDA_EVENT_DE_CREAR`
- **THEN** `#panelAgendas` selecciona la fila de esa agenda y el calendario principal muestra los
  eventos de ese usuario, no los del usuario logueado

#### Scenario: Tarea con desarrollador que tiene usuario y agenda propia
- **WHEN** la tarea abierta tiene un `COD_DESARROLLADOR` cuyo `COD_USUARIO` vinculado tiene una
  agenda en `PROC_GET_AGENDA_EVENT_DE_CREAR`
- **THEN** `#panelAgendas` selecciona la fila de esa agenda y el calendario principal muestra los
  eventos de ese usuario

#### Scenario: Sin candidato o candidato sin agenda propia
- **WHEN** no hay `nroTicket`/`nroTarea`, o el candidato resuelto no tiene agenda propia
- **THEN** `#panelAgendas` mantiene el comportamiento existente (selección de la agenda propia del
  usuario logueado, si la tiene)

#### Scenario: Selección inicial espera a que se resuelvan ticket/tarea antes de aplicarse
- **WHEN** la carga de agendas (`PROC_GET_AGENDA_EVENT_DE_CREAR`) termina antes que la resolución del
  origen (`PROC_GET_INFO_TICKET_PORTAL` o `GET_ASIGNACION_DESARROLLADORES`)
- **THEN** la selección inicial de `#panelAgendas` espera a que el origen también resuelva (éxito o
  error) antes de aplicarse, para no seleccionar la agenda propia primero y luego "saltar" a la del
  responsable

### Requirement: Preselección automática editable

Tanto la Descripción autocompletada como la agenda preseleccionada por origen (ticket o tarea, en
`#panelAgendas` y, como efecto, en `#ddlAgendaPrincipal`) SHALL seguir siendo editables por el
usuario antes de grabar el evento, sin ningún control deshabilitado ni bloqueado a causa de esta
precarga.

#### Scenario: Usuario cambia la agenda principal preseleccionada
- **WHEN** el modal de nuevo evento abre con `#ddlAgendaPrincipal` preseleccionado automáticamente
  (por responsable de ticket o desarrollador de tarea, vía la selección de `#panelAgendas`)
- **THEN** el usuario puede elegir una agenda distinta en `#ddlAgendaPrincipal` antes de grabar, y el
  evento se graba con la agenda finalmente elegida

### Requirement: Alta manual sin origen no se ve afectada

Cuando `abm/agendaEventoTickets` se abre sin `nroTicket` ni `nroTarea` en el querystring, ni la
Descripción ni la selección de agenda (`#panelAgendas`, `#ddlAgendaPrincipal`) SHALL verse afectadas
por este cambio.

#### Scenario: Apertura sin ticket ni tarea
- **WHEN** el usuario abre `abm/agendaEventoTickets` sin `nroTicket` ni `nroTarea`
- **THEN** `#txtDescripcion` abre vacío y la selección de agenda se comporta igual que antes de este
  cambio (agenda propia del usuario logueado en `#panelAgendas`, reflejada en
  `window._cod_agenda_seleccionada`)
