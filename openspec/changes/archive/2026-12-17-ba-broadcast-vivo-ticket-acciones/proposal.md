Tarea JKmate #7221

## Why

En `abm/detalleTicket` y `abm/detalleTicketInterno`, el refresco en vivo entre sesiones que tienen
abierto el mismo ticket depende hoy de un único disparador: el envío de un mensaje de chat (broadcast
SignalR sobre `onMensajeTicketRecibido_<codReclamo>`, ver capabilities `chat-en-vivo-mensajes`).
Editar la información del ticket, vincular/crear una tarea asociada, cargar una cotización interna,
asociar/editar un presupuesto o agendar un usuario solo refrescan localmente para quien hizo la
acción: otra sesión abierta sobre el mismo ticket no lo ve hasta que alguien escriba un mensaje de
chat después, o recargue la página (F5).

## What Changes

- Nuevo canal de broadcast SignalR genérico por ticket, `onTicketActualizadoRecibido_<codReclamo>`,
  independiente del canal de chat existente (que no se modifica). El payload lleva un campo `tipo`
  (valores: `INFO`, `TAREA`, `COTIZACION_INTERNA`, `PRESUPUESTO`, `AGENDA`) además de `desde` (mismo
  criterio de "eco ignorado" por identidad propia que ya usa el canal de chat).
- `abm/detalleTicketInterno` se suscribe a ese canal en el `onLoad` (igual patrón que
  `ControlesChat.ReSend` del chat) y, al recibir un broadcast, despacha según `tipo` al
  `recargarXxx()` puntual que ya existe (`recargarInfoTicket`, `recargarTareas`,
  `recargarPresupuesto`, `recargarInformacionAgenda`, recarga de cotizaciones internas) en vez de
  disparar siempre toda la cadena.
- `abm/detalleTicket` se suscribe al mismo canal y despacha solo los tipos que le aplican (`INFO`,
  `PRESUPUESTO`, `AGENDA`) — no tiene paneles de tareas vinculadas ni de cotizaciones internas.
- Se agrega el disparo del broadcast (`ControlesChat.Send("", payload, evento)` con el `tipo`
  correspondiente) en cada punto de entrada existente que hoy solo refresca localmente:
  - Editar información del ticket (`BTN_GUARDAR_INFO_CLICK`) → `tipo: INFO`.
  - Vincular/crear tarea asociada desde `detalleTicketInterno`
    (`BTN_CONFIRMAR_VINCULAR_TAREA_CLICK` / `BTN_GUARDAR_VINCULAR_TAREA_NUEVA_CLICK`) → `tipo: TAREA`.
  - Alta de cotización interna (`FORM_SCRIPTS.js`, flujo de cotización) → `tipo: COTIZACION_INTERNA`.
  - Asociar/editar presupuesto: el guardado real ocurre dentro de `abm/emisioncomprobantev2`
    (cargado en un iframe desde `detalleTicketInterno`/`detalleTicket`, ver `#framePresupuesto`), no
    en el formulario contenedor. Ese formulario emite el broadcast (`tipo: PRESUPUESTO`) al guardar
    exitosamente el comprobante, construyendo `onTicketActualizadoRecibido_<codReclamo>` a partir del
    `cod_reclamo` recibido por querystring (mismo patrón de wrapper silencioso duplicado que
    `abm/misTareas`, ver design.md).
  - Agendar un usuario: el guardado real ocurre dentro de `abm/agendaEventoTickets` (iframe
    `#frameAgenda`), no en el formulario contenedor. Ese formulario emite el broadcast
    (`tipo: AGENDA`) al guardar exitosamente el evento de agenda, construyendo
    `onTicketActualizadoRecibido_<codReclamo>` a partir del `nroTicket` recibido por querystring
    (mismo patrón que `abm/misTareas`).
  - `abm/misTareas` (`#modal-agregar-tarea`), al vincular/asignar una tarea a un ticket, también
    dispara el mismo broadcast (`tipo: TAREA`) sobre el `codReclamo` de esa tarea, aunque ese
    formulario no tenga el ticket abierto — es el único emisor fuera de `detalleTicketInterno`.
- El wrapper silencioso (try/catch, nunca un `BSAlert`) que ya envuelve `ControlesChat.Send()` del
  chat se reusa para este canal nuevo.

## Capabilities

### New Capabilities
- `detalle_ticket_interno/broadcast-acciones-ticket-sin-chat`: canal de broadcast genérico por
  `tipo` para que cualquier sesión de `abm/detalleTicketInterno` sobre el mismo ticket refresque el
  panel correspondiente (info, tareas, cotización interna, presupuesto, agenda) sin depender de un
  mensaje de chat ni de F5; incluye el disparo desde `abm/misTareas` al vincular/asignar una tarea.
- `detalle_ticket/broadcast-acciones-ticket-sin-chat`: suscripción de `abm/detalleTicket` al mismo
  canal, despachando solo los tipos que le aplican (info, presupuesto, agenda).

### Modified Capabilities
(ninguna — el canal y el comportamiento de `chat-en-vivo-mensajes` no cambian; el nuevo canal es
independiente)

## Impact

- Código/formularios afectados:
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-17042249-BTN_GUARDAR_INFO_CLICK.js`
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-170772560-BTN_CONFIRMAR_VINCULAR_TAREA_CLICK.js`
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-170772572-BTN_GUARDAR_VINCULAR_TAREA_NUEVA_CLICK.js`
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` (alta de
    cotización interna, ~línea 2639)
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_ONLOAD.js` (suscripción al
    canal nuevo)
  - `JK3-ADA/Forms/1126613961-emisioncomprobantev2/eventos/*.js` (archivo exacto de guardado a
    confirmar al tomar el formulario) — disparo del broadcast `tipo: PRESUPUESTO`.
  - `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/*.js` (archivo exacto de guardado a
    confirmar al tomar el formulario) — disparo del broadcast `tipo: AGENDA`.
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_ONLOAD.js` (suscripción al canal
    nuevo)
  - Formulario `abm/misTareas`, modal `#modal-agregar-tarea` (disparo del broadcast nuevo)
  - Rutas exactas de formularios y archivos `.js` a confirmar contra el estado actual del VFS al
    aplicar (`obtener_estado_formulario` / lectura fresca de `eventos/`), dado que algunos nombres de
    archivo en la tarea de origen aparecen truncados.
- Tools MCP para el cambio estructural: ninguna — este change no agrega/modifica controles ni
  columnas de grilla, solo código de eventos ya existentes (editable directamente en `eventos/`,
  según "Escritura sobre el VFS" de `CLAUDE.md`).
- Cambios de BD: sin cambios de esquema. El canal usa `ControlesChat.Send/ReSend` (SignalR), no un
  webservice/procedure nuevo; los `recargarXxx()` ya consultan sus procedures existentes.
- Dependencias nuevas a declarar en `dependencias.json`: ninguna.
