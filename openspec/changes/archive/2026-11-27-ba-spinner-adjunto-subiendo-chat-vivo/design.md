## Context

Ver `proposal.md` - Why. El mecanismo de chat en vivo (`ba-chat-vivo-detalle-ticket`,
`ba-adjuntos-spinner-chat-vivo`) ya resuelve el "no aparece sin F5" con dos broadcasts sobre el mismo
canal `onMensajeTicketRecibido_<codReclamo>` (destino `""`, vía `ControlesChat.Send`/`ReSend`):

- Primer broadcast: emitido por `enviarMensaje()` apenas `PROC_INS_MEN_TICKET_PORTAL` confirma el
  insert, payload `{ desde }`.
- Segundo broadcast: emitido al final de `guardarAdjuntosReclamo()` (función `async`, recorre
  secuencialmente `subirArchivoBase64AServidor` + `guardarRegistroAdjuntoEnBd` por cada adjunto),
  mismo payload `{ desde }`.

En ambos formularios (`170421168-detalleTicket`, `170421176-detalleTicketInterno`) el listener de
`ControlesChat.ReSend` sobre ese canal simplemente llama a `recargarMensajes()` (y otras recargas) sin
inspeccionar el payload más allá de `desde`. `recargarMensajes()` dispara en paralelo
`PROC_GET_HITOS_TICKET_PORTAL` (devuelve, por mensaje, `ADJUNTOS` = cantidad de filas ya guardadas en
`ARCHIVOS_ADJUNTOS_SAC`) y `PROC_GET_ADJUNTOS_TICKET_PORTAL` (filas reales). `construirBloqueAdjunto(hito)`
decide qué renderizar: si `hito.ADJUNTOS > 0` pero `window.adjuntosPorMensaje` todavía no tiene la
entrada para ese `COD_MENSAJE_CLIENTE`, renderiza el spinner (`loader-carga-primary`); si
`hito.ADJUNTOS` es 0, no renderiza nada.

El problema: en el primer broadcast, `hito.ADJUNTOS` es 0 porque el adjunto recién se está subiendo
(la fila en `ARCHIVOS_ADJUNTOS_SAC` todavía no existe) -- no hay forma de que `construirBloqueAdjunto`
sepa "este mensaje va a tener un adjunto" sin que alguien se lo diga explícitamente.

## Goals / Non-Goals

**Goals:**
- Que la pestaña receptora sepa, desde el primer broadcast, cuántos adjuntos tiene pendientes un
  mensaje recién insertado, para forzar el spinner sin depender del conteo real en BD.
- Mantener el comportamiento ya correcto del segundo broadcast (resolución del adjunto real) sin
  tocarlo.

**Non-Goals:**
- No se cambia `PROC_GET_HITOS_TICKET_PORTAL` ni su columna `ADJUNTOS` (seguiría contando solo lo
  guardado -- es el dato correcto para la carga inicial de la página, donde no hay "pendiente").
- No se persiste el estado de "adjunto pendiente" en BD -- es puramente un dato de UI en memoria del
  cliente, vigente solo mientras la pestaña receptora espera el segundo broadcast.
- No se toca `enviarMensajeInterno()` (detalleTicketInterno) -- no emite broadcast de chat en vivo hoy,
  y no es parte de esta tarea extenderlo a ese flujo.

## Decisions

### 1. El conteo de adjuntos pendientes viaja en el payload del primer broadcast, no en una consulta aparte
Alternativa descartada: que la pestaña receptora, al recibir el primer broadcast, dispare una consulta
extra para "¿este mensaje va a traer adjuntos?" -- no hay ningún SP que responda eso (no existe una
tabla de "adjuntos en cola"), y agregar uno es DDL/lógica nueva de servidor para un dato que el emisor
ya tiene gratis en el cliente (la cantidad de filas en su propia grilla de carga, antes de llamar a
`guardarAdjuntosReclamo()`). Payload del primer broadcast pasa de `{ desde }` a
`{ desde, codMensaje, adjuntosPendientes }`, incluyendo `codMensaje`/`adjuntosPendientes` solo si la
grilla de carga del emisor tiene al menos un archivo.

### 2. El listener guarda el pendiente en un mapa en memoria (`window.adjuntosPendientesPorMensaje`), consultado por `construirBloqueAdjunto`
`construirBloqueAdjunto(hito)` pasa a renderizar el spinner si `hito.ADJUNTOS > 0`
**O** `window.adjuntosPendientesPorMensaje` tiene una entrada para `hito.COD_MENSAJE_CLIENTE` sin que
`window.adjuntosPorMensaje` ya tenga esa clave resuelta. El listener de `ControlesChat.ReSend` escribe
esa entrada (`adjuntosPendientesPorMensaje[codMensaje] = adjuntosPendientes`) antes de llamar a
`recargarMensajes()` cuando el payload trae `adjuntosPendientes > 0`.

Alternativa descartada: mutar directamente el array de `hitos` ya traído por
`PROC_GET_HITOS_TICKET_PORTAL` para forzar `ADJUNTOS = N` en el mensaje nuevo -- más fragil, porque
`recargarMensajes()` dispara las dos consultas en paralelo (no hay garantía de orden) y el mensaje
nuevo todavía podría no estar en la respuesta de `PROC_GET_HITOS_TICKET_PORTAL` si esta corre antes de
que el insert esté visible por alguna razón de timing -- un mapa aparte sobrevive independientemente de
qué mensajes trajo esa consulta puntual.

### 3. Limpieza del mapa de pendientes al resolverse el segundo broadcast
Cuando llega el segundo broadcast (sin `adjuntosPendientes` en el payload, o con un payload que ya no
lo declara) y `recargarMensajes()` vuelve a correr, `parchearAdjuntosRenderizados()`/
`construirBloqueAdjunto()` ya tienen la entrada real en `window.adjuntosPorMensaje` -- en ese momento se
borra la entrada de `adjuntosPendientesPorMensaje` para ese `codMensaje` (evita que quede un pendiente
"fantasma" si, por ejemplo, el usuario reabre el chat o se dispara una recarga manual después).

## Risks / Trade-offs

- [El emisor cierra la pestaña o pierde conexión justo después del primer broadcast, antes de que
  `guardarAdjuntosReclamo()` termine (y por lo tanto antes del segundo broadcast)] → La pestaña
  receptora queda con el spinner de ese mensaje indefinidamente, hasta un F5. Mismo riesgo que ya existe
  hoy en el estado post-`ba-adjuntos-spinner-chat-vivo` (sin el segundo broadcast, el adjunto tampoco
  aparecería nunca) -- no es una regresión nueva de este change, y está fuera de alcance resolverlo acá
  (no hay heartbeat/timeout definido para el chat en vivo).
- [Mensaje con adjuntos que fallan al subir (`catch` ya existente en `guardarAdjuntosReclamo()`, ver
  `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js:1736`)] → El segundo
  broadcast igual se emite al final del loop (pase lo que pase con cada adjunto individual), así que el
  spinner siempre se resuelve -- si el adjunto que falló nunca se guardó, `recargarMensajes()` trae
  `ADJUNTOS = 0` real para ese mensaje y el bloque directamente no se renderiza (sin spinner colgado).
