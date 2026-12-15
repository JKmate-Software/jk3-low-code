## MODIFIED Requirements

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
