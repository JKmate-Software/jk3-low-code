# agenda_evento_tickets/descripcion-modal-evento Specification

## Purpose

Define el tamaño visible por defecto del campo Descripción en la modal de alta/vista de evento de
`abm/agendaEventoTickets`, para que el usuario pueda leer y redactar una descripción larga sin tener
que agrandar el control manualmente.

## Requirements

### Requirement: El textarea de Descripción se muestra con una altura visible mayor por defecto
En la modal `#modalNuevoEvento` (HTML del control HTMLBOX `CONTROL_CALENDARIO_MODAL`) de
`abm/agendaEventoTickets`, el `<textarea id="txtDescripcion">` SHALL tener el atributo `rows="6"`
(en lugar del `rows="3"` previo a este cambio) y SHALL renderizarse con una altura visible de
`150px` (vía la regla CSS `#modalNuevoEvento textarea.form-control { height: 150px; }`), tanto al
dar de alta un evento nuevo como al ver o editar uno existente. El `height` explícito es necesario
porque la clase `.form-control` (Bootstrap 4) fija por sí sola una altura de una sola línea a
cualquier elemento que la use — sin este override, el atributo `rows` por sí solo no alcanza a
agrandar el área visible del control.

#### Scenario: Alta de un evento nuevo
- **WHEN** un usuario abre `#modalNuevoEvento` vía `abrirModalNuevoEvento`
- **THEN** `#txtDescripcion` se renderiza con `rows="6"` y una altura visible de `150px`

#### Scenario: Vista o edición de un evento existente
- **WHEN** un usuario abre `#modalNuevoEvento` vía `abrirModalEditarEvento` para un evento ya
  cargado
- **THEN** `#txtDescripcion` se renderiza con `rows="6"` y una altura visible de `150px`, mostrando
  el texto existente en un área visible más alta que antes de este cambio

### Requirement: El cambio de alto no altera el resto del layout de la modal
El resto de los campos de `#modalNuevoEvento` (incluida la fila `#filaTicketAsociado` con
`#txtNroTicket`, `#txtClienteTicket`, `#txtContactoTicket` y el botón `#btnVerTicket`) SHALL
mantener su posición y comportamiento sin cambios tras aumentar el alto de `#txtDescripcion`.

#### Scenario: La modal con ticket asociado sigue mostrando sus campos correctamente
- **WHEN** se abre `#modalNuevoEvento` para un evento con `COD_RECLAMO` no nulo
- **THEN** `#filaTicketAsociado` y sus campos, y `#btnVerTicket` cuando corresponde, se muestran
  igual que antes de este cambio, sin solaparse ni desalinearse con el textarea de Descripción
