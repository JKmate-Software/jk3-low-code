**Tarea JKmate:** #6962 -- Chat en vivo + fix alerta falsa en detalleTicket/detalleTicketInterno (notificaciones socket)

## Why

`detalleTicket`/`detalleTicketInterno` ya emiten una notificación dirigida por SignalR cuando llega
un mensaje nuevo, pero (1) muestran un error falso al usuario cuando el destinatario simplemente no
está conectado (estado esperado, no una falla), y (2) ningún lado escucha esa notificación para
refrescarse solo -- el receptor tiene que recargar la página a mano para ver el mensaje, los
adjuntos, la info del ticket o la agenda actualizados. Además, la campana y el listado de
notificaciones reales de `pruebaAdjuntos` no se sincronizan en vivo entre pestañas/ventanas de una
misma sesión, muy probablemente por el mismo problema de conexión SignalR no confiable fuera de la
pestaña que originó el cambio.

## What Changes

- En `enviarNotificacionSocketSilenciosa()` de `170421168-detalleTicket` y
  `170421176-detalleTicketInterno`: dejar de mostrar cualquier aviso visible al usuario cuando
  `ControlesChat.Send()` falla por destinatario no conectado (ya esperado), tanto si el destino está
  conectado como si no.
- Implementar chat en vivo completo en ambos formularios: escuchar la notificación dirigida por
  `ControlesChat.ReSend` y, al llegar un mensaje nuevo del otro lado, refrescar sin F5 el chat, los
  adjuntos, la info del ticket y la agenda (reusando `recargarMensajes()`, `recargarInfoTicket()`,
  `recargarPresupuesto()`, `actualizarContadorAdjuntos()`, `recargarInformacionAgenda()` y sus
  equivalentes en `detalleTicketInterno`), filtrando el eco de los propios envíos.
- Agregar indicador de "usuario escribiendo" en ambos formularios, con el mismo throttle (~600ms) que
  ya usa `pruebaAdjuntos?nroTicket`.
- Diagnosticar y corregir la conexión SignalR de la campana (`Portal de Tickets/plantilla.js`) y del
  listado de `pruebaAdjuntos?testNotificacion=1` para que el conteo/listado se actualice en vivo en
  cualquier pestaña/ventana abierta de la sesión, no solo en la que generó el cambio.

## Capabilities

### New Capabilities
- `detalle_ticket/chat-en-vivo-mensajes`: recepción en vivo (sin F5) de mensajes nuevos vía
  `ControlesChat.ReSend` en `abm/detalleTicket`, con refresco de chat/adjuntos/info/agenda e
  indicador de "escribiendo".
- `detalle_ticket_interno/chat-en-vivo-mensajes`: mismo comportamiento para `abm/detalleTicketInterno`.

### Modified Capabilities
- `detalle_ticket/notificacion-mensaje-nuevo`: agrega el requisito de que un fallo de
  `ControlesChat.Send` por destinatario no conectado no muestre ningún aviso visible al usuario.
- `detalle_ticket_interno/notificacion-mensaje-nuevo`: mismo requisito para la vista admin.
- `portal_de_tickets/campana-notificaciones`: el requisito de actualización en vivo del badge por
  `ControlesChat.ReSend` pasa a exigir que la conexión SignalR sea confiable en cualquier
  pestaña/ventana abierta de la sesión, no solo en la que originó el cambio.
- `prueba_adjuntos/vista-notificaciones-reales`: el listado de `?testNotificacion=1` pasa a
  actualizarse en vivo (nueva notificación o marcado como vista) también cuando el cambio se originó
  en otra pestaña/ventana de la misma sesión.

## Impact

- Código: `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_onLoad.js` (o el evento que
  hoy define `enviarNotificacionSocketSilenciosa()`/`enviarMensaje()`), ídem
  `170421176-detalleTicketInterno`. Patrón de referencia:
  `JK3-ADA/Forms/170421180-pruebaAdjuntos/eventos/170421180-FORM_onLoad.js`
  (`chatPruebaIniciarSignalR()`).
- Código: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`
  (`inicializarCampanaNotificaciones()`, `cargarCantidadCampanaNotificaciones()`) para el fix de
  conexión multi-pestaña.
- Código: `JK3-ADA/Forms/170421180-pruebaAdjuntos/eventos/170421180-FORM_onLoad.js` solo si el
  diagnóstico del punto de la campana confirma que la causa raíz está en código compartido con
  `pruebaAdjuntos` -- no se modifica su comportamiento de prototipo (`CHAT_PRUEBA`).
- Tools MCP: cambios de estructura (de haberlos, p.ej. nuevos controles para el indicador de
  "escribiendo") vía `crear_control`/`modificar_control`; el JS de eventos ya existentes se edita
  directo en `eventos/*.js` y requiere `compilar_y_previsualizar` después.
- BD: sin cambios de esquema esperados -- el mecanismo de notificación dirigida
  (`PROC_INS_NOTIF_MSJ_TICKET`, `PROC_GET_CANT_NOTIF_MSJ_TICKET`, canales `onNotifMsjTicketRecibido_*`)
  ya existe y no se modifica.
- Dependencias: sin nuevas dependencias de webservice/browser/reporte esperadas -- reusa
  `ControlesChat` ya presente en los tres formularios.
