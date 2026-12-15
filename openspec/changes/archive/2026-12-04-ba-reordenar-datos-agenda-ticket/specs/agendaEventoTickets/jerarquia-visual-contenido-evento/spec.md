## MODIFIED Requirements

### Requirement: Contenido del bloque de responsable según contexto
El bloque de "responsable" de cada evento (`.fc-event-responsable`, pintado por
`pintarContenidoEvento()` en `eventos/170421186-FORM_SCRIPTS.js`) SHALL mostrar un contenido distinto
según si el calendario está en contexto de ticket (`_codClienteTicket` seteado -- vista embebida
desde `detalleTicketInterno`) y, dentro de ese contexto, según si el evento es "propio" o de "otra
agenda" del cliente (`extendedProps.marcadoComoCliente`, expuesto por `mapearEventos()`):

- Sin contexto de ticket (`_codClienteTicket` no seteado -- vista normal de "mi agenda" desde el
  sidebar, incluyendo ver la agenda de otro usuario seleccionada en `GRIDAGENDAS`): el bloque
  muestra `extendedProps.clienteReclamo` (nombre del cliente del evento), cuando exista. Si el
  evento no tiene cliente resuelto (evento libre, sin ticket asociado), el bloque queda vacío/oculto.
- Con contexto de ticket (`_codClienteTicket` seteado) y evento propio (`marcadoComoCliente` false,
  proveniente de `PROC_GET_EVT_X_USU_TICKETS`): el bloque muestra `extendedProps.clienteReclamo`
  (nombre del cliente del ticket), cuando exista -- deja de quedar vacío/oculto. Si el evento no
  tiene cliente resuelto, el bloque queda vacío/oculto, igual que en el resto de los casos.
- Con contexto de ticket (`_codClienteTicket` seteado) y evento de otra agenda del cliente
  (`marcadoComoCliente` true, proveniente de `PROC_GET_EVTOS_X_CLIENTE`): el bloque muestra, en dos
  líneas propias, primero `extendedProps.clienteReclamo` (nombre del cliente) y debajo
  `extendedProps.responsableTexto` (nombre de la agenda/usuario a la que pertenece ese evento), para
  que el operador pueda distinguir tanto el cliente como de quién es el evento.
- Usuario cliente del portal (`_usuario.DE_CREAR == 0`, `_es_cliente` true) viendo su propia agenda:
  el bloque muestra `extendedProps.responsableTexto` (nombre de la agenda), nunca
  `clienteReclamo` -- todos sus eventos vienen de `PROC_GET_EVTOS_X_USU_CLIENTE`, que puede traer
  eventos de más de una agenda de su propia cuenta (confirmado contra el DDL: el join es contra
  `CU.COD_USUARIO` del propio usuario, no limitado a una única agenda), y `clienteReclamo` siempre
  resolvería al mismo cliente logueado (redundante); el nombre de la agenda sí distingue de quién es
  cada evento dentro de la cuenta.

#### Scenario: Vista normal de "mi agenda" con evento que tiene cliente resuelto
- **WHEN** se abre `abm/agendaEventoTickets` sin `nroTicket` en la URL (vista normal del sidebar) y
  el calendario pinta un evento cuyo `extendedProps.clienteReclamo` no es nulo
- **THEN** el bloque de responsable muestra el nombre de ese cliente, no el nombre de la agenda

#### Scenario: Vista normal viendo la agenda de otro usuario, evento sin cliente resuelto
- **WHEN** se abre `abm/agendaEventoTickets` sin `nroTicket` en la URL, el usuario tiene `DE_CREAR`
  habilitado y selecciona en `GRIDAGENDAS` la agenda de otro usuario, y el calendario pinta un
  evento de esa agenda cuyo `extendedProps.clienteReclamo` es nulo (evento libre, sin ticket)
- **THEN** el bloque de responsable queda vacío, sin mostrar el nombre de la agenda ni ningún otro
  texto

#### Scenario: Vista embebida desde ticket, evento propio
- **WHEN** se abre `abm/agendaEventoTickets` embebido desde `detalleTicketInterno` (con `nroTicket`
  en la URL y `_codClienteTicket` resuelto) y el calendario pinta un evento devuelto por
  `PROC_GET_EVT_X_USU_TICKETS` (`extendedProps.marcadoComoCliente` false) cuyo `clienteReclamo` no
  es nulo
- **THEN** el bloque de responsable muestra el nombre de ese cliente, ya no queda vacío/oculto

#### Scenario: Vista embebida desde ticket, evento propio sin cliente resuelto
- **WHEN** se abre `abm/agendaEventoTickets` embebido desde `detalleTicketInterno` y el calendario
  pinta un evento devuelto por `PROC_GET_EVT_X_USU_TICKETS` (`extendedProps.marcadoComoCliente`
  false) cuyo `clienteReclamo` es nulo (evento libre, sin ticket asociado)
- **THEN** el bloque de responsable queda vacío/oculto, igual que hoy

#### Scenario: Vista embebida desde ticket, evento de otra agenda del cliente
- **WHEN** se abre `abm/agendaEventoTickets` embebido desde `detalleTicketInterno` y el calendario
  pinta un evento devuelto por `PROC_GET_EVTOS_X_CLIENTE` cuya `COD_AGENDA` es distinta de la
  seleccionada (`extendedProps.marcadoComoCliente` true)
- **THEN** el bloque de responsable muestra, en dos líneas, primero el nombre del cliente
  (`clienteReclamo`) y debajo el nombre de la agenda/usuario (`responsableTexto`) a la que pertenece
  ese evento

### Requirement: Distribución del contenido del evento en el calendario
El contenido interno de cada evento renderizado por FullCalendar en `abm/agendaEventoTickets`
(`eventos/170421186-FORM_SCRIPTS.js`) SHALL mostrar, dentro del bloque `fc-event-main`, cuatro partes
visualmente diferenciadas en vez de un único nodo de texto plano, en este orden:
- El identificador (`#COD_RECLAMO` o `T#COD_ASIGNACION_JK3`, según corresponda) presentado como badge
  (fondo propio, bordes redondeados) ubicado arriba a la izquierda en pantallas de ancho normal.
- El rango horario del evento (hora de inicio y hora de fin, sin fecha, ej. `10:30 - 11:30`) ubicado
  arriba a la derecha, en la misma fila que el identificador cuando ambos entran; si no entran juntos
  en el mismo renglón, el rango horario baja a su propio renglón debajo del identificador en vez de
  recortarse o forzar overflow horizontal.
- El bloque de "responsable" debajo de la fila del identificador/rango horario, cuando corresponda
  mostrarlo (el texto que contiene -- nombre de agenda, nombre de cliente, ninguno, o cliente y
  nombre de agenda en dos líneas propias -- se determina según el `Requirement: Contenido del bloque
  de responsable según contexto` de esta misma capability). El bloque de responsable puede ocupar
  una o dos líneas según ese contenido, sin dejar de considerarse una única parte del contenido del
  evento a efectos de este orden.
- La descripción del evento (nombre del evento) en una línea propia, debajo de la línea (o líneas)
  del responsable (o en el lugar que esta ocuparía, si quedó oculta por no tener contenido).

En pantallas angostas (ancho de viewport 768px o menos), el rango horario SHALL mostrarse primero
(a la izquierda) y el badge del identificador SHALL mostrarse después (a la derecha) dentro de esa
misma fila superior -- orden invertido respecto a pantallas de ancho normal.

#### Scenario: Evento de ticket en pantalla de ancho normal
- **WHEN** el calendario pinta un evento cuyo origen es un ticket (`COD_RECLAMO` no nulo, prefijo
  `#345435` armado por `mapearEventos()`), con horario de 10:30 a 11:30, en un viewport de ancho normal
  (mayor a 768px)
- **THEN** el bloque del evento muestra el badge `#345435` arriba a la izquierda, `10:30 - 11:30` arriba
  a la derecha (o debajo del identificador si no entran juntos), el bloque de responsable (con el
  contenido que corresponda según contexto, en una o dos líneas) debajo, y la descripción del evento en
  una línea propia debajo del responsable

#### Scenario: Evento de tarea en pantalla de ancho normal
- **WHEN** el calendario pinta un evento cuyo origen es una tarea interna (`COD_ASIGNACION_JK3` no
  nulo, prefijo `T#2390` armado por `mapearEventos()`), con horario de 12:00 a 12:30, en un viewport de
  ancho normal (mayor a 768px)
- **THEN** el bloque del evento muestra el badge `T#2390` arriba a la izquierda, `12:00 - 12:30` arriba
  a la derecha (o debajo del identificador si no entran juntos), el bloque de responsable (con el
  contenido que corresponda según contexto, en una o dos líneas) debajo, y la descripción del evento en
  una línea propia debajo del responsable

#### Scenario: Pantalla angosta invierte el orden de la fila superior
- **WHEN** el calendario se ve en un viewport angosto (768px o menos)
- **THEN** el rango horario del evento aparece primero (a la izquierda) y el badge del identificador
  aparece después (a la derecha), en vez del orden de pantallas de ancho normal

#### Scenario: Descripción del evento con el prefijo de ID ya incluido en el dato de origen
- **WHEN** `evento.NOMBRE_EVENTO` ya trae el mismo prefijo de ID concatenado al principio (por
  ejemplo `"T#6127 - Test PW orden kanban 1790173514418"`, producto del texto autocompletado al
  agendar -- ver proposal.md, Why)
- **THEN** la línea de descripción muestra el texto sin ese prefijo duplicado (en el ejemplo,
  `"Test PW orden kanban 1790173514418"`), ya que el ID se pinta aparte en la fila superior

#### Scenario: Evento "ambar" dentro de ticket con responsable en dos líneas
- **WHEN** se abre `abm/agendaEventoTickets` embebido desde `detalleTicketInterno` y el calendario
  pinta un evento de otra agenda del cliente (`extendedProps.marcadoComoCliente` true), cuyo bloque
  de responsable muestra cliente y nombre de agenda en dos líneas según
  `Requirement: Contenido del bloque de responsable según contexto`
- **THEN** la descripción del evento se sigue mostrando en su propia línea, debajo de ambas líneas
  del bloque de responsable, sin alterar el orden relativo de identificador/horario -> responsable ->
  descripción
