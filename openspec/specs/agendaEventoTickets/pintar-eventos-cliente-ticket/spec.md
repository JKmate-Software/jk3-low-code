# pintar-eventos-cliente-ticket Specification

## Purpose

Evita que un cliente quede agendado dos veces en el mismo horario con distintos operadores,
mostrando en el calendario de `abm/agendaEventoTickets` los eventos ya existentes del cliente del
ticket junto con los del responsable.

## Requirements

### Requirement: Eventos del cliente del ticket pintados junto a los del responsable

En `abm/agendaEventoTickets`, cuando el calendario se abre con un ticket asociado (`nroTicket` en la
URL) y ese ticket tiene un cliente resuelto (`COD_CLIENTE_TICKET` de `PROC_GET_INFO_TICKET_PORTAL`
no nulo), la función `obtenerEventos()` del evento de formulario `FORM_SCRIPTS`
(`eventos/170421186-FORM_SCRIPTS.js`) SHALL traer, además de los eventos del responsable ya
seleccionado (`PROC_GET_EVTOS_X_USUARIO`, comportamiento sin cambios), los eventos del cliente del
ticket vía el nuevo procedure `PROC_GET_EVTOS_X_CLIENTE` (filtrando por `EVENTOS.COD_CLIENTE`), para
el mismo rango de fechas visible (`FECHA_DESDE`/`FECHA_HASTA`), y pintar ambos conjuntos en el mismo
calendario.

#### Scenario: Ticket con cliente que tiene eventos propios

- **WHEN** se abre `abm/agendaEventoTickets` con un `nroTicket` cuyo cliente asociado
  (`COD_CLIENTE_TICKET`) tiene eventos vigentes en el rango de fechas visible del calendario
- **THEN** el calendario muestra tanto los eventos del responsable seleccionado (igual que hoy) como
  los eventos de ese cliente, sin que unos reemplacen a los otros

#### Scenario: Ticket con cliente sin eventos propios

- **WHEN** se abre `abm/agendaEventoTickets` con un `nroTicket` cuyo cliente asociado no tiene eventos
  en el rango de fechas visible
- **THEN** el calendario muestra únicamente los eventos del responsable, sin errores ni eventos
  adicionales

#### Scenario: Sin ticket asociado

- **WHEN** se abre `abm/agendaEventoTickets` sin `nroTicket` en la URL (alta de evento libre, no desde
  un ticket)
- **THEN** el calendario se comporta igual que hoy: solo se cargan los eventos del responsable
  seleccionado, sin invocar `PROC_GET_EVTOS_X_CLIENTE`

### Requirement: Color distintivo para los eventos del cliente del ticket

Un evento devuelto por `PROC_GET_EVTOS_X_CLIENTE` cuya `COD_AGENDA` NO sea la agenda actualmente
seleccionada en `#panelAgendas` SHALL pintarse con un color distinto al color default/responsable
(`#3788d8`), al verde de "realizado" (`#c8e6c9`), al gris de "ticket finalizado" (`#6c757d`) y al
morado de evento de tarea (`#7e57c2`), para que el operador identifique de un vistazo que ese bloque
corresponde a una cita ya existente del cliente en OTRA agenda y no a un evento de la agenda que está
mirando. Un evento del cliente cuya `COD_AGENDA` SÍ sea la agenda seleccionada SHALL pintarse igual
que un evento propio (color default/responsable), ya que el operador está viendo esa agenda
directamente.

#### Scenario: Evento del cliente en otra agenda se distingue visualmente

- **WHEN** el calendario pinta un evento que proviene de `PROC_GET_EVTOS_X_CLIENTE` y su `COD_AGENDA`
  es distinta de la agenda seleccionada en `#panelAgendas`
- **THEN** ese evento usa el color distintivo de "evento del cliente", distinto de los demás colores
  ya usados en el calendario

#### Scenario: Evento del cliente en la agenda seleccionada se ve como un evento propio

- **WHEN** el calendario pinta un evento que proviene de `PROC_GET_EVTOS_X_CLIENTE` y su `COD_AGENDA`
  es la misma agenda seleccionada en `#panelAgendas`
- **THEN** ese evento usa el color default/responsable (`#3788d8`), no el color distintivo de cliente

#### Scenario: El color de un mismo evento cambia según la agenda seleccionada

- **WHEN** el operador cambia la fila seleccionada en `#panelAgendas` a una agenda distinta de la del
  evento
- **THEN** ese evento, que antes se veía con el color default/responsable (por pertenecer a la
  agenda que estaba seleccionada), pasa a verse con el color distintivo de cliente, sin necesidad de
  recargar la página

### Requirement: Sin duplicado visual cuando el responsable es también el creador del evento del cliente

Si el responsable del ticket es también `EVENTOS.COD_USUARIO_CREADOR` de un evento que además
pertenece al cliente del ticket (`EVENTOS.COD_CLIENTE` = cliente del ticket), ese evento SHALL
aparecer una sola vez en el calendario (con el color de evento del cliente), no duplicado una vez
por cada fuente.

#### Scenario: Evento creado por el propio responsable para el cliente del ticket

- **WHEN** un evento tiene `COD_USUARIO_CREADOR` igual al responsable seleccionado y `COD_CLIENTE`
  igual al cliente del ticket, y por lo tanto aparece tanto en la respuesta de
  `PROC_GET_EVTOS_X_USUARIO` como en la de `PROC_GET_EVTOS_X_CLIENTE`
- **THEN** el calendario muestra un único bloque para ese `COD_EVENTO`, no dos superpuestos
