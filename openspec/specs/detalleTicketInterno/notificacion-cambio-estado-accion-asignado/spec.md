# notificacion-cambio-estado-accion-asignado Specification

## Purpose

Define cuándo y a quién se notifica, vía notificación dirigida (`TIPO_NOTIF = 7`), que el usuario
interno asignado a un ticket (`COD_USUARIO_ASIGNADO`) debe enterarse de un cambio de `ESTADO` y/o de
"Accion" (`RESULTADO_RECLAMO`) hecho por otra persona, distinguiéndola de la notificación equivalente
al cliente (`TIPO_NOTIF = 2`, ver `detalleTicketInterno/notificacion-cambio-estado-ticket`), que no
se modifica.

## Requirements

### Requirement: Notificación al asignado cuando cambia el ESTADO y el actor no es el asignado
Cuando una acción sobre el ticket persiste exitosamente un cambio de categoría gruesa de `ESTADO` (el
`ESTADO` resultante difiere, en categoría, del `ESTADO` previo a la acción) y quien ejecuta la acción
(`_usuario.COD_USUARIO` o, en `PROC_GRABAR_EVT_TICKETS`, `P_COD_USUARIO_ACTOR`) es distinto del
usuario asignado vigente del ticket (`COD_USUARIO_ASIGNADO`), el sistema SHALL registrar una
notificación de tipo "cambio de estado/Accion (asignado)" (`TIPO_NOTIF = 7`) dirigida a
`COD_USUARIO_DESTINO = COD_USUARIO_ASIGNADO`, con `ESTADO_NUEVO` igual al texto del `ESTADO` nuevo y
`ACCION_NUEVA` nula, y enviarla por `ControlesChat.Send` al canal
`onNotifMsjTicketRecibido_U<COD_USUARIO_ASIGNADO>`. Esto aplica, como mínimo, a las mismas vías que
ya cubre la notificación al cliente: guardar la edición del ticket (`BTN_GUARDAR_INFO_CLICK`),
finalizar el ticket (`PROC_CERRAR_TICKET_PORTAL`), asociar una factura
(`PROC_ASOCIAR_FACTURA_TICKET`), agendar un evento (`PROC_GRABAR_EVT_TICKETS`, que calcula el cruce
de categoría y dispara el alta en la misma transacción, exponiendo
`HUBO_NOTIF_ASIGNADO`/`COD_USUARIO_NOTIF_ASIGNADO` en el `RETURNS`) y asociar un presupuesto nuevo
(vía el `MutationObserver` sobre el iframe de `emisioncomprobantev2`).

#### Scenario: Operador cambia el estado de un ticket asignado a otro usuario
- **WHEN** el usuario 34 guarda, vía `BTN_GUARDAR_INFO_CLICK`, un cambio de `ESTADO` que cruza de
  categoría en un ticket cuyo `COD_USUARIO_ASIGNADO` vigente es 501
- **THEN** se registra una notificación `TIPO_NOTIF = 7` con `COD_USUARIO_DESTINO = 501`,
  `ESTADO_NUEVO` igual al nuevo estado y `ACCION_NUEVA` nula, y se emite el socket a
  `onNotifMsjTicketRecibido_U501`

#### Scenario: El cliente cambia el estado de su propio ticket
- **WHEN** el cliente dueño del ticket, desde `abm/detalleTicket`, dispara una acción que cruza de
  categoría de `ESTADO` en un ticket cuyo asignado es el usuario 501
- **THEN** se registra la misma notificación `TIPO_NOTIF = 7` al usuario 501, además de la
  notificación al cliente (`TIPO_NOTIF = 2`) que ya se dispara hoy sin cambios

#### Scenario: Cambio de estado al agendar un evento
- **WHEN** `PROC_GRABAR_EVT_TICKETS` detecta que agendar el evento cruza la categoría de `ESTADO` del
  ticket y el actor (`P_COD_USUARIO_ACTOR`) es distinto del asignado
- **THEN** el propio procedure inserta la notificación `TIPO_NOTIF = 7` en la misma transacción y
  expone `HUBO_NOTIF_ASIGNADO`/`COD_USUARIO_NOTIF_ASIGNADO` para que `agendaEventoTickets` emita el
  socket

### Requirement: Notificación al asignado cuando cambia solo la Accion, sin cruce de categoría de ESTADO
Cuando se guarda la edición del ticket (`BTN_GUARDAR_INFO_CLICK` / `PROC_INS_MEN_TICKET_PORTAL`) con
un `RESULTADO_RECLAMO` ("Accion") distinto del vigente antes de guardar, sin que la categoría de
`ESTADO` resultante cruce respecto a la previa, y quien guarda es distinto del asignado vigente, el
sistema SHALL registrar una notificación `TIPO_NOTIF = 7` dirigida al asignado con `ESTADO_NUEVO`
nulo y `ACCION_NUEVA` igual a la descripción (`RESULTADOS_RECLAMOS.DESCRIPCION`) de la Accion nueva.
Esta variante solo aplica al guardado de edición: es el único punto donde un operador elige una
Accion de forma independiente del `ESTADO`.

#### Scenario: Cambio de Accion sin cambio de categoría de estado
- **WHEN** el usuario 34 guarda, vía `BTN_GUARDAR_INFO_CLICK`, un nuevo `RESULTADO_RECLAMO` cuya
  categoría de `ESTADO` asociada es igual a la vigente antes de guardar, en un ticket asignado al
  usuario 501
- **THEN** se registra una notificación `TIPO_NOTIF = 7` con `COD_USUARIO_DESTINO = 501`,
  `ESTADO_NUEVO` nulo y `ACCION_NUEVA` igual a la descripción de la Accion nueva

### Requirement: Notificación unificada cuando ESTADO y Accion cambian en la misma operación
Cuando el guardado de edición cambia, en la misma operación, tanto la categoría de `ESTADO` como la
Accion, y el actor es distinto del asignado, el sistema SHALL registrar UNA sola notificación
`TIPO_NOTIF = 7` con `ESTADO_NUEVO` y `ACCION_NUEVA` ambos no nulos, en vez de dos notificaciones
sueltas. El cliente SHALL seguir recibiendo únicamente su notificación `TIPO_NOTIF = 2` habitual
(solo `ESTADO_NUEVO`), sin ninguna mención a la Accion.

#### Scenario: Guardado que cambia estado y acción a la vez
- **WHEN** el usuario 34 guarda `BTN_GUARDAR_INFO_CLICK` cambiando en la misma operación la categoría
  de `ESTADO` y el `RESULTADO_RECLAMO`, en un ticket asignado al usuario 501
- **THEN** el usuario 501 recibe UNA sola notificación `TIPO_NOTIF = 7` con `ESTADO_NUEVO` y
  `ACCION_NUEVA` ambos completos; el cliente dueño del ticket recibe su notificación `TIPO_NOTIF = 2`
  de siempre, sin mención a la Accion

### Requirement: Sin autonotificación cuando el actor es el propio asignado
Cuando quien ejecuta cualquiera de las acciones anteriores (cambio de `ESTADO`, de Accion, o ambos)
es el propio usuario asignado vigente del ticket, el sistema SHALL NOT registrar ninguna notificación
`TIPO_NOTIF = 7` para ese usuario. La notificación al cliente (`TIPO_NOTIF = 2`), si corresponde,
SHALL seguir disparándose con normalidad.

#### Scenario: El asignado cambia el estado de su propio ticket
- **WHEN** el usuario 501, asignado vigente del ticket, guarda `BTN_GUARDAR_INFO_CLICK` cambiando la
  categoría de `ESTADO`
- **THEN** no se registra ninguna notificación `TIPO_NOTIF = 7` para el usuario 501; si el ticket
  tiene cliente, su notificación `TIPO_NOTIF = 2` se dispara igual que hoy

### Requirement: Sin notificación cuando ninguna de las dos cosas cambió
Cuando el guardado de edición no cambia ni la categoría de `ESTADO` ni la Accion respecto a los
valores vigentes antes de guardar, el sistema SHALL NOT registrar ninguna notificación
`TIPO_NOTIF = 7`, sin importar quién la ejecute.

#### Scenario: Guardado sin cambios de estado ni de Accion
- **WHEN** el usuario 34 guarda `BTN_GUARDAR_INFO_CLICK` sin cambiar ni la categoría de `ESTADO` ni
  el `RESULTADO_RECLAMO` vigentes
- **THEN** no se registra ninguna notificación `TIPO_NOTIF = 7` para el asignado
