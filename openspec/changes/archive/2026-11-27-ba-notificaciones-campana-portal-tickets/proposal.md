**Tarea JKmate:** #6971 -- Rediseñar notificaciones de mensajes de ticket: campana con dropdown + aviso de cambio de estado al cliente

## Why

Hoy la única UI real para consultar y marcar como vistas las notificaciones de mensajes de ticket es
un prototipo de prueba (`abm/pruebaAdjuntos?testNotificacion=1`), al que la campana de "Portal de
Tickets" redirige con `window.open` en una pestaña nueva. Esto quedó así tras `ba-chat-vivo-detalle-ticket`,
que dejó funcionando el mecanismo de notificación dirigida (procedures + canales SignalR) pero nunca
le dio una UI definitiva. Además, hoy no existe ningún aviso cuando un ticket cambia de ESTADO, por lo
que el cliente no se entera de que su ticket avanzó salvo que vuelva a entrar manualmente.

## What Changes

- La campana de "Portal de Tickets" deja de navegar a `pruebaAdjuntos` y pasa a abrir un
  dropdown/tooltip in-place con el listado de notificaciones pendientes del usuario logueado
  (**BREAKING** para quien dependa del comportamiento actual de navegación de la campana).
- El listado agrupa por ticket los mensajes nuevos (mismo criterio que el prototipo), separa
  claramente notificaciones de "mensaje nuevo" vs "cambio de estado" (nunca combinadas en una fila),
  permite marcar cada fila como vista y marcar todas de una, y actualiza el badge en vivo al marcar.
- Cada fila sigue linkeando al ticket (`detalleTicket` o `detalleTicketInterno` según rol).
- `abm/pruebaAdjuntos?testNotificacion=1` deja de ser la vía de acceso a notificaciones reales (el
  prototipo en sí no se modifica ni se elimina).
- Nuevo aviso al cliente cuando el ESTADO de su ticket cambia, disparado desde
  `detalleTicketInterno` (evento `BTN_GUARDAR_INFO_CLICK`, que es donde hoy se persiste el cambio de
  ESTADO del reclamo).
- Cuando el destinatario de un mensaje nuevo ya tiene ese mismo ticket abierto en vivo (chat en vivo
  de `ba-chat-vivo-detalle-ticket`), se suprime la notificación de "mensaje nuevo" para ese ticket en
  `detalleTicket` y `detalleTicketInterno` (ya se lo muestra el chat en vivo).
- El dropdown agrega un botón "Ver todas las notificaciones" al pie del listado, como placeholder sin
  funcionalidad todavía (el formulario que debería abrir no existe aún — queda para un change futuro).
- Al entrar a `detalleTicket`/`detalleTicketInterno`, el formulario marca como vistas las
  notificaciones de "mensaje nuevo" pendientes de ESE ticket puntual para el usuario/cliente actual
  (`PROC_MARCAR_VISTA_NOTIF_TICKET`). Esto complementa la supresión por chat en vivo: cubre el caso en
  que la supresión no llegó a actuar (p. ej. condición de carrera entre el envío del mensaje y la
  suscripción del chat en vivo), evitando que quede una notificación pendiente de un mensaje que el
  usuario ya está viendo porque entró al ticket.

## Capabilities

### New Capabilities
- `detalleTicketInterno/notificacion-cambio-estado-ticket`: alta de notificación dirigida al cliente
  dueño del ticket cuando su ESTADO cambia desde `detalleTicketInterno`, distinguible del tipo
  "mensaje nuevo" en el listado de la campana.

### Modified Capabilities
- `portal_de_tickets/campana-notificaciones`: se agregan los requerimientos del dropdown in-place
  (listado agrupado por ticket, marcar vista individual/masiva, actualización en vivo del badge,
  navegación al ticket) y se remueve el requerimiento de navegar directo a
  `pruebaAdjuntos?testNotificacion=1` al hacer click en la campana.
- `detalle_ticket/notificacion-mensaje-nuevo`: se agrega la condición de supresión cuando el
  destinatario (usuario asignado) ya tiene el chat en vivo de ese ticket abierto.
- `detalle_ticket_interno/notificacion-mensaje-nuevo`: se agrega la condición de supresión cuando el
  destinatario (cliente dueño del ticket) ya tiene el chat en vivo de ese ticket abierto.
- `portal_de_tickets/campana-notificaciones`: se agrega el botón placeholder "Ver todas las
  notificaciones".
- `detalle_ticket/notificacion-mensaje-nuevo` y `detalle_ticket_interno/notificacion-mensaje-nuevo`:
  se agrega el auto-marcado como vista de las notificaciones de ese ticket al entrar al formulario.

## Impact

- **Código/formularios afectados**:
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (y su HTML): nueva UI de dropdown, reemplaza
    `irANotificacionesCampana()`; reutiliza `cargarCantidadCampanaNotificaciones()`/
    `inicializarCampanaNotificaciones()` existentes.
  - `JK3-ADA/Forms/170421180-pruebaAdjuntos/eventos/170421180-FORM_onLoad.js`: lógica de referencia a
    trasladar conceptualmente (`notifRealCargarListado()`, `notifRealAgruparPorTicket()`,
    `notifRealMarcarVistaCods()`, `notifRealEnviarSocketSilencioso()`, `notifRealUrlTicket()`), el
    prototipo en sí no se edita salvo que el desarrollo detecte necesidad puntual.
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-17042249-BTN_GUARDAR_INFO_CLICK.js`:
    alta de notificación de cambio de ESTADO.
  - `JK3-ADA/Forms/170421168-detalleTicket/` y `170421176-detalleTicketInterno/`: lógica de supresión
    de notificación cuando el chat en vivo de ese ticket ya está abierto en el destinatario, y nueva
    lógica en `FORM_onLoad` de ambos que marca como vistas las notificaciones pendientes de ese ticket
    para el usuario/cliente actual.
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`: botón placeholder "Ver todas las
    notificaciones" en el dropdown, sin handler (el formulario destino no existe todavía).
- **Tools MCP para el cambio estructural**: `crear_evento_control`/`modificar_control` si el dropdown
  requiere un control nuevo en la plantilla o en los formularios de detalle; el resto es edición de
  eventos `.js` ya existentes (no requiere tool estructural).
- **Cambios de BD**: a definir en `design.md` si el aviso de cambio de estado reutiliza
  `PROC_INS_NOTIF_MSJ_TICKET` con un tipo/motivo nuevo o requiere tabla/campo nuevo — cualquier DDL
  resultante va a `db-scripts/<Formulario>/pendientes/` según `CLAUDE.md`, nunca directo.
- **Dependencias nuevas**: ninguna prevista (reutiliza procedures y canales SignalR ya linkeados);
  si el análisis técnico detecta un procedure/webservice nuevo a linkear, se declara en
  `dependencias/dependencias.json` del formulario correspondiente con confirmación explícita.
