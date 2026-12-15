# notificacion-cambio-estado-ticket Specification

## Purpose

Define cuándo y a quién se notifica, vía notificación dirigida, que la categoría gruesa de `ESTADO`
de un ticket cambió (`TIPO_NOTIF = 2`), distinguiéndola del tipo "mensaje nuevo" en el listado de la
campana. Dispara desde cualquier acción que cruce esa categoría (`ESTADOS_RECLAMOS.ESTADO`): guardar
la edición del ticket o finalizarlo (`detalleTicketInterno`), asociar una factura
(`PROC_ASOCIAR_FACTURA_TICKET`), agendar un evento (`agendaEventoTickets` / `PROC_GRABAR_EVT_TICKETS`)
o asociar un presupuesto nuevo (vía el iframe de `emisioncomprobantev2`).

## Requirements

### Requirement: Notificación dirigida al cliente dueño del ticket cuando cambia la categoría de ESTADO, desde cualquier acción que la cruce
Cuando una acción sobre el ticket persiste exitosamente un cambio de categoría gruesa de `ESTADO` (el
`ESTADO` resultante difiere, en categoría, del `ESTADO` previo a la acción), el sistema SHALL
registrar una notificación de tipo "cambio de estado" (`TIPO_NOTIF = 2`) dirigida a
`COD_CLIENTE_DESTINO = estadoActual.codClienteTicket` y enviarla por `ControlesChat.Send` dirigido al
canal `onNotifMsjTicketRecibido_C<codClienteTicket>` del cliente dueño del ticket. Esta notificación
SHALL ser distinguible del tipo "mensaje nuevo" para que el listado de la campana nunca la combine
con una notificación de mensaje en una misma fila. Esto aplica, como mínimo, a: guardar la edición
del ticket (`BTN_GUARDAR_INFO_CLICK`), finalizar el ticket (`PROC_CERRAR_TICKET_PORTAL`), asociar una
factura (`PROC_ASOCIAR_FACTURA_TICKET`), agendar un evento (`PROC_GRABAR_EVT_TICKETS`, que calcula el
cruce de categoría y dispara el alta en la misma transacción, exponiendo
`HUBO_CAMBIO_ESTADO`/`COD_CLIENTE_NOTIF` en el `RETURNS` para que el JS emita el socket) y asociar un
presupuesto nuevo (detectado vía `MutationObserver` sobre el cierre del modal del iframe de
`emisioncomprobantev2`, que no dispara un callback directo).

#### Scenario: Cambio de estado exitoso al guardar la edición
- **WHEN** `BTN_GUARDAR_INFO_CLICK` guarda el ticket con `ESTADO` nuevo cuya categoría difiere de la
  anterior, en un ticket cuyo `estadoActual.codClienteTicket` es `501`
- **THEN** se registra una notificación de tipo "cambio de estado" con `COD_CLIENTE_DESTINO = 501` y
  se emite `ControlesChat.Send` con destino `"C501"` sobre el canal `onNotifMsjTicketRecibido_C501`

#### Scenario: Cambio de estado al finalizar el ticket
- **WHEN** se finaliza un ticket (`PROC_CERRAR_TICKET_PORTAL`) cuya categoría de `ESTADO` cambia
- **THEN** se registra y emite la misma notificación de "cambio de estado" que un guardado de edición

#### Scenario: Cambio de estado al agendar un evento
- **WHEN** `PROC_GRABAR_EVT_TICKETS` detecta que agendar el evento cruza la categoría de `ESTADO` del
  ticket
- **THEN** el propio procedure inserta la notificación de "cambio de estado" en la misma transacción
  y expone `HUBO_CAMBIO_ESTADO`/`COD_CLIENTE_NOTIF` para que `agendaEventoTickets` emita el socket

### Requirement: Sin notificación cuando la acción no cambia la categoría de ESTADO
Cuando una de las acciones anteriores persiste el ticket sin que la categoría de `ESTADO` resultante
difiera de la previa a la acción, el sistema SHALL NOT registrar ni emitir ninguna notificación de
cambio de estado.

#### Scenario: Guardado sin cambio de categoría de estado
- **WHEN** `BTN_GUARDAR_INFO_CLICK` guarda el ticket pero la categoría de `ESTADO` resultante es
  igual a la que tenía antes de abrir el formulario
- **THEN** no se registra ninguna notificación de tipo "cambio de estado"
