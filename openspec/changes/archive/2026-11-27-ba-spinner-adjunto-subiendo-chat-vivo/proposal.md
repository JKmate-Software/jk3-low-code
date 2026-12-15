**Tarea JKmate:** #7005 -- Chat en vivo: mostrar spinner de adjunto pendiente mientras se sube (detalleTicket/detalleTicketInterno)

## Why

El change `ba-adjuntos-spinner-chat-vivo` resolvió que el adjunto de un mensaje recibido en vivo en
otra pestaña aparezca sin F5, agregando un segundo broadcast emitido recién cuando el adjunto termina
de guardarse. Pero ese spec asumía que, mientras tanto, la pestaña receptora mostraría el spinner de
"adjunto pendiente" (el mismo `loader-carga-primary` que ya usa la carga inicial del chat). En la
práctica no es así: `construirBloqueAdjunto()` solo renderiza el spinner cuando `hito.ADJUNTOS > 0`, y
ese campo lo calcula `PROC_GET_HITOS_TICKET_PORTAL` contando filas ya guardadas en
`ARCHIVOS_ADJUNTOS_SAC` -- en el momento del primer broadcast (mensaje insertado, adjunto todavía
subiéndose) ese conteo es 0, así que el bloque no se renderiza (nada, ni spinner). Recién con el
segundo broadcast, cuando el adjunto ya está guardado, aparece directo resuelto. El resultado
observable es correcto (no hace falta F5), pero el usuario nunca ve el estado de carga intermedio,
que sí se ve en la carga inicial del chat cuando hay una carrera real entre
`PROC_GET_HITOS_TICKET_PORTAL` y `PROC_GET_ADJUNTOS_TICKET_PORTAL`.

Confirmado en prueba manual por BAUTISTAR el 2026-11-27 (tarea #7005).

## What Changes

- El primer broadcast que emite `enviarMensaje()` (antes de que `guardarAdjuntosReclamo()` suba y
  guarde los adjuntos) va a incluir en su payload el `COD_MENSAJE_CLIENTE` del mensaje recién
  insertado y la cantidad de adjuntos pendientes de subir (contados sobre la grilla de carga del
  emisor, antes de iniciar la subida) -- solo cuando esa cantidad es mayor a 0.
- La pestaña receptora, al recibir ese primer broadcast con adjuntos pendientes declarados, va a
  forzar que `construirBloqueAdjunto()` renderice el bloque con el spinner para ese
  `COD_MENSAJE_CLIENTE` aunque `PROC_GET_HITOS_TICKET_PORTAL` todavía devuelva `ADJUNTOS = 0` para ese
  mensaje -- sin esperar la carrera incidental entre esa consulta y
  `PROC_GET_ADJUNTOS_TICKET_PORTAL` que hoy es la única forma (no confiable) de ver el spinner.
- Al llegar el segundo broadcast (adjunto ya guardado, mecanismo ya existente de
  `ba-adjuntos-spinner-chat-vivo`), el bloque se resuelve igual que hoy -- sin cambios en ese tramo.
- Sin componente de UI nuevo: se reutiliza el mismo bloque/spinner que `construirBloqueAdjunto()` ya
  renderiza cuando `window.adjuntosPorMensaje` no tiene la entrada para ese mensaje.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `detalle_ticket/chat-en-vivo-mensajes`: el spinner de adjunto pendiente debe mostrarse desde el
  primer broadcast (mensaje insertado, adjunto todavía subiéndose), no solo cuando una carrera
  incidental entre dos consultas lo deja ver.
- `detalle_ticket_interno/chat-en-vivo-mensajes`: mismo requisito que el anterior, para la vista
  admin.

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` -- función
    `enviarMensaje()` (incluir conteo de adjuntos pendientes y `COD_MENSAJE_CLIENTE` en el primer
    broadcast), función `construirBloqueAdjunto()` (considerar adjuntos pendientes declarados por
    broadcast, no solo `hito.ADJUNTOS`).
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_ONLOAD.js` -- listener de
    `ControlesChat.ReSend` sobre `chatTicketEventoMensaje` (guardar el conteo de adjuntos pendientes
    recibido antes de llamar a `recargarMensajes()`).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` -- mismo cambio,
    función `enviarMensaje()` y `construirBloqueAdjunto()` (no afecta a `enviarMensajeInterno()`, que
    no emite broadcast de chat en vivo).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_ONLOAD.js` -- mismo cambio en
    el listener de `ControlesChat.ReSend`.
- **Tools MCP para el cambio estructural**: ninguna -- es edición directa de JS de eventos ya
  existentes (`enviarMensaje()`, `construirBloqueAdjunto()` no son eventos nuevos), permitido por
  `CLAUDE.md` sin pasar por `crear_evento_*`. Tras cada tanda de cambios, de todos modos corresponde
  `compilar_y_previsualizar` (ver AGENTS.md de cada formulario).
- **Cambios de BD**: sin cambios de esquema -- no hay tarea de DDL/INSERT en este change (el conteo de
  adjuntos pendientes se arma en el cliente, sobre la grilla de carga, no en el procedure).
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`, se reutiliza `ControlesChat` y los webservices ya linkeados sin
  modificar su firma.
