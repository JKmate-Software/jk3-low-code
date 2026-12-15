**Tarea JKmate:** #6502 -- Notificaciones 1 a 1 de mensaje nuevo en tickets + campanita en plantilla (prueba COD_USUARIO=34)

## Why

Hoy, cuando un cliente o un admin manda un mensaje nuevo en el detalle de un ticket
(`abm/detalleTicket` / `abm/detalleTicketInterno`), la otra parte no recibe ningún aviso en tiempo
real -- se entera recién si vuelve a entrar al ticket. Se quiere validar, acotado a un único usuario
de prueba (`COD_USUARIO=34`), el mecanismo de notificación dirigida (1 a 1, vía sockets) que después
podría generalizarse a todos los usuarios.

## What Changes

- Al enviar un mensaje visible para la otra parte en `abm/detalleTicket` (cliente) o
  `abm/detalleTicketInterno` (admin), se emite una notificación dirigida (nunca broadcast) al
  destinatario correspondiente (usuario asignado o cliente dueño del ticket) vía
  `ControlesChat.Send`, reutilizando el mecanismo de sockets ya probado en `abm/pruebaAdjuntos`, sin
  tocar su prototipo existente (tabla/SPs `*_CHAT_PRUEBA`, vista `?notificaciones=1`).
- Nueva tabla y stored procedures dedicados a notificaciones de mensajes reales de ticket
  (independientes de `CHAT_PRUEBA`).
- Nuevo ícono de campana con badge de pendientes en el top bar de la plantilla "Portal de Tickets",
  visible únicamente para `COD_USUARIO=34`.
- Nuevo webservice liviano de conteo de notificaciones pendientes, consultado por la plantilla al
  cargar la página (para sobrevivir a un refresh) y actualizado en vivo por sockets.
- Nueva vista de notificaciones en `abm/pruebaAdjuntos`, activada por un parámetro de URL propio (no
  `?notificaciones=1`, que ya usa el prototipo de chat de prueba), con acción para marcar como vista.

## Capabilities

### New Capabilities
- `detalle_ticket/notificacion-mensaje-nuevo`: al enviar un mensaje desde el cliente, notificar
  dirigido al usuario/desarrollador asignado al ticket (o no notificar si no hay asignado).
- `detalle_ticket_interno/notificacion-mensaje-nuevo`: al enviar un mensaje visible para el cliente
  desde el admin, notificar dirigido al cliente dueño del ticket.
- `portal_de_tickets/campana-notificaciones`: ícono de campana + badge de pendientes en el top bar,
  acotado a `COD_USUARIO=34`, con webservice de conteo para sobrevivir a un refresh.
- `prueba_adjuntos/vista-notificaciones-reales`: vista de listado/marcado de notificaciones reales de
  ticket en `abm/pruebaAdjuntos`, activada por un parámetro de URL propio, en paralelo al prototipo
  de notificaciones de `CHAT_PRUEBA` ya existente (que no se modifica).

### Modified Capabilities
(ninguna -- no se cambia el comportamiento de ningún requirement ya documentado; `CHAT_PRUEBA` y su
vista `?notificaciones=1` quedan intactos)

## Impact

- **Código/formularios afectados**:
  - `JK3-ADA/Forms/170421168-detalleTicket/` (evento `BTN_ENVIAR_CLICK` → `enviarMensaje()` en
    `eventos/170421168-FORM_SCRIPTS.js`): agregar el disparo de notificación dirigida tras el insert
    exitoso de `PROC_INS_MEN_TICKET_PORTAL`.
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/`: agregar el disparo de notificación dirigida en
    el evento de envío correcto (a confirmar en `design.md` entre `BUTTON_ENVIAR_CLICK` y
    `BUTTON_ENVIAR_INTERNO_CLICK` -- solo el mensaje visible al cliente debe notificar).
  - `JK3-ADA/Forms/170421180-pruebaAdjuntos/`: nuevo bloque en `eventos/170421180-FORM_onLoad.js`
    para la vista de notificaciones reales (parámetro de URL propio), en paralelo al bloque existente
    de `?notificaciones=1`.
  - `JK3-ADA/Plantillas/Portal de Tickets/`: nuevo ícono de campana + badge + llamada al webservice
    de conteo en el top bar.
- **Tools MCP para el cambio estructural**: `crear_control` (ícono de campana + badge en la
  plantilla, si no existe ya un contenedor reusable en el top bar), `crear_evento_control` /
  edición directa de `.js` existentes para los eventos de envío ya creados,
  `crear_webservice_desde_procedure` (webservice de conteo, una vez creado el SP), `linkear_webservice_formulario`
  (declarar el webservice de conteo en la plantilla y los SPs nuevos en los tres formularios),
  `compilar_y_previsualizar` tras cada tanda de cambios.
- **Cambios de BD**: sí -- tabla nueva de notificaciones de mensajes de ticket + stored procedures
  nuevos (insertar notificación, contar pendientes, listar pendientes del usuario actual, marcar
  vista(s)). El detalle de nombres y estructura se define en `design.md`; el script SQL va a
  `db-scripts/<Formulario>/pendientes/<nombre>.sql` (a definir en qué formulario, ver `tasks.md`) y
  requiere confirmación explícita del desarrollador antes de aplicarse -- no se ejecuta directo.
- **Dependencias nuevas a declarar** (`dependencias/dependencias.json` de cada formulario, tras
  confirmación explícita):
  - `170421168-detalleTicket`: el/los webservice(s) nuevo(s) de notificación que use ese formulario.
  - `170421176-detalleTicketInterno`: ídem.
  - `170421180-pruebaAdjuntos`: webservices de listado/conteo/marcar-vista de notificaciones reales.
  - Plantilla "Portal de Tickets": webservice de conteo de pendientes.
