**Tarea JKmate:** #7114 -- Mostrar bsNotify (toast) al recibir notificaciones, con validacion de chat en vivo abierto

## Why

Hoy una notificación nueva solo se refleja en el badge de la campana del top bar (`Portal de
Tickets`) y en el dropdown que se abre al hacer click: el usuario no tiene ningún aviso visual
inmediato en pantalla si no abre la campana. Se pide agregar un toast (`BSNotify`, ya usado como
patrón estándar en 15+ eventos del repo) que se dispare en el mismo momento en que llega la
notificación en vivo, para que el usuario la note sin acción manual — salvo cuando ya está viendo esa
conversación en el chat del ticket, caso en el que el toast sería redundante.

## What Changes

- Al recibir una notificación propia en vivo (mismo canal `onNotifMsjTicketRecibido_U<COD_USUARIO>` /
  `_C<COD_CLIENTE>` que ya actualiza el badge, vía `ControlesChat.ReSend` en
  `reconectarCampanaNotificaciones()` de `plantilla.js`), se dispara en simultáneo un `BSNotify` con
  el contenido de la notificación.
- Para notificaciones de tipo "mensaje nuevo" (`TIPO_NOTIF` mensaje), el toast muestra además el
  avatar del remitente (iniciales + color de perfil), reutilizando el mismo patrón visual que ya usan
  `avatarConNombre()`/`getIniciales()` (`misTareas`) y `notifAvatarRemitente()`/`notifIniciales()`
  (`notificaciones`) — mismo color por defecto `#3B82F6`.
- Antes de disparar el toast de una notificación de "mensaje nuevo", se valida si el usuario ya está
  viendo esa conversación puntual: si el ticket de la notificación coincide con el ticket
  actualmente abierto en `abm/detalleTicket` / `abm/detalleTicketInterno`, el toast de esa
  notificación puntual NO se dispara (el resto de notificaciones — otro ticket, u otro tipo — sí
  dispara normalmente). Esta comparación es client-side, contra el ticket ya cargado en la página
  (mismo criterio que ya usa el auto-marcado de `notificacion-mensaje-nuevo`, que filtra
  `COD_RECLAMO` contra el ticket abierto) — **no** es el chequeo de presencia de destinatario por
  SignalR que `notificacion-mensaje-nuevo` descartó explícitamente por poco confiable; son mecanismos
  distintos.
- Otros tipos de notificación (cambio de estado, presupuesto aprobado/rechazado, ticket asignado,
  evento agendado) usan un toast genérico (texto/título, sin la validación de chat abierto — no son
  conversación de chat). "Ticket asignado"/"evento agendado" sí muestran avatar (de quien
  asignó/agendó, ya parseado del texto); "cambio de estado" y "presupuesto aprobado/rechazado" no
  muestran avatar ni nombre de usuario (no hay persona real identificada en esos tipos).
- Todo toast (cualquier `TIPO_NOTIF`) incluye un botón a la izquierda con ícono
  `icon-corner-down-right` que navega al ticket correspondiente, reusando la misma resolución de ruta
  que ya usa el link del dropdown de la campana. El layout del toast ubica ese botón a la izquierda;
  cuando hay avatar, va arriba a la derecha con el mensaje centrado debajo; sin avatar, el mensaje
  ocupa el espacio central.

## Capabilities

### New Capabilities
- `portal_de_tickets/toast-notificacion-recibida`: toast `BSNotify` disparado en simultáneo con la
  actualización de la campana al recibir una notificación propia en vivo; con avatar del remitente
  para notificaciones de mensaje nuevo; con supresión del toast cuando el ticket de la notificación
  de mensaje nuevo coincide con el ticket ya abierto en `detalleTicket`/`detalleTicketInterno`.

### Modified Capabilities
_(sin cambios de requirement en capabilities existentes — `campana-notificaciones` sigue describiendo
el badge/dropdown tal cual está; el toast es un requirement nuevo y separado, no una modificación de
ese contrato)_

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` — punto de disparo del toast, junto al
    refresco del badge en `reconectarCampanaNotificaciones()`/`alRecibirNotificacionPropia` (hoy ese
    hook solo dispara el auto-marcado de cada formulario; se agrega ahí o al lado la invocación del
    toast).
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` y
    `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` — exponer de
    alguna forma (a definir en design.md) el ticket actualmente abierto, para que la plantilla pueda
    comparar y suprimir el toast de mensaje nuevo cuando corresponde.
  - `JK3-ADA/Forms/170771189-notificaciones/eventos/170771189-FORM_SCRIPTS.js` — candidato a reusar
    `notifAvatarRemitente()`/`notifIniciales()` ya existentes ahí si el avatar del toast se arma en el
    mismo archivo o se copia el patrón (ver design.md).
- **Tools MCP**: ninguna — es JS de eventos ya existentes, no requiere `crear_control`/
  `modificar_control` ni nuevos controles de formulario. `Plantillas` sigue el mismo esquema de
  checkout por desarrollador que `Forms`; confirmar que "Portal de Tickets" está montada antes de
  tocarla.
- **Cambios de BD**: sin cambios de esquema (reutiliza `PROC_GET_CANT_NOTIF_MSJ_TICKET`,
  `PROC_LIST_NOTIF_MSJ_TICKET`, canal `onNotifMsjTicketRecibido_*` ya existentes).
- **Dependencias nuevas**: ninguna — no se linkea ningún webservice/browser/reporte nuevo.
