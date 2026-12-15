## Context

Ver `proposal.md` - Why. `recargarMensajes()` (en `FORM_SCRIPTS.js` de ambos formularios) ya dispara
en paralelo `PROC_GET_HITOS_TICKET_PORTAL` (texto) y `PROC_GET_ADJUNTOS_TICKET_PORTAL` (adjuntos), y
`construirBloqueAdjunto()`/`parchearAdjuntosRenderizados()` ya resuelven la condición de carrera
original entre esas dos consultas dentro de una misma llamada (ver comentario
`ba-fix-adjuntos-chat-comentarios-detalle-ticket` en el código): si `window.adjuntosPorMensaje` todavía
no tiene la entrada para un `COD_MENSAJE_CLIENTE`, se renderiza un bloque con `loader-carga-primary`;
cuando los adjuntos llegan, se parchea in-place. Ese mecanismo ya es exactamente lo que pide la tarea
7003 -- el problema no es de UI, es que la pestaña receptora del chat en vivo nunca vuelve a llamar
`recargarMensajes()` una vez que el adjunto termina de guardarse en la otra pestaña.

La causa raíz (confirmada leyendo `enviarMensaje()` y `guardarAdjuntosReclamo()` en ambos
formularios): `enviarMensaje()` emite `chatTicketEnviarSilencioso(..., window.chatTicketEventoMensaje)`
inmediatamente después de insertar el mensaje (`PROC_INS_MEN_TICKET_PORTAL`), y recién después llama a
`guardarAdjuntosReclamo(resultados)` -- función `async` que sube cada adjunto con
`subirArchivoBase64AServidor()` + `guardarRegistroAdjuntoEnBd()` en un loop secuencial con `await`. El
broadcast ya salió antes de que esa subida termine, así que la pestaña receptora consulta
`PROC_GET_ADJUNTOS_TICKET_PORTAL` cuando el adjunto todavía no existe en la base, y no hay ningún
segundo aviso cuando sí existe.

## Goals / Non-Goals

**Goals:**
- Que la pestaña receptora del chat en vivo termine viendo el adjunto resuelto sin F5, reusando el
  spinner/patching que ya existe para la carga inicial.
- Mantener el texto del mensaje apareciendo de inmediato (primer broadcast sin cambios).

**Non-Goals:**
- No se cambia el mecanismo general de `ControlesChat`/SignalR, ni el canal usado
  (`onMensajeTicketRecibido_<codReclamo>`), ni el filtro de eco por `desde`.
- No se cambia cómo se guardan los adjuntos (`subirArchivoBase64AServidor`,
  `guardarRegistroAdjuntoEnBd`) ni su contrato con el backend.
- No se agrega un canal/evento nuevo -- se reutiliza el mismo canal de mensajes.
- No se toca el prototipo `pruebaAdjuntos`/`CHAT_PRUEBA`.

## Decisions

- **Reutilizar el canal `onMensajeTicketRecibido_<codReclamo>` para el segundo aviso**, en vez de
  crear un canal/evento nuevo (`onAdjuntosTicketListos_<codReclamo>` o similar). El listener ya
  existente en `FORM_ONLOAD.js` de ambos formularios reacciona a cualquier payload de ese canal
  llamando a `recargarMensajes()` -- no hace falta tocar el listener. Alternativa descartada: un canal
  dedicado a "adjuntos listos", que obligaría a registrar un segundo `ControlesChat.ReSend()` y
  duplicar el filtro de eco sin ganar nada (el costo de un `recargarMensajes()` extra ya es aceptado
  hoy en el flujo normal).
- **Emitir el segundo broadcast solo si el mensaje tenía adjuntos**, al final de
  `guardarAdjuntosReclamo()` (dentro del `if (adjuntos.length === 0) { ...; return; }` ya existente se
  sigue sin emitir nada -- ese camino no necesita un segundo aviso). El broadcast se emite después del
  loop `for (const val of adjuntos) { ... }`, sin condicionarlo al éxito individual de cada adjunto:
  si alguno falló (rama `catch` ya existente, con `BSAlert` visible al que lo subió), el broadcast
  igual dispara `recargarMensajes()` en la otra pestaña, que mostrará los adjuntos que sí se guardaron
  y dejará sin resolver (loader visible) los que fallaron -- mismo comportamiento que ya tendría esa
  pestaña tras un F5 en ese escenario de fallo parcial, así que no hace falta un caso especial.
- **No esperar a que el segundo broadcast confirme entrega antes de limpiar la grilla de adjuntos ni
  de llamar al `recargarMensajes()` propio del emisor**: se agrega el `Send()` nuevo a continuación de
  la línea que ya llama `recargarMensajes()` al final de `guardarAdjuntosReclamo()` (la del emisor),
  sin alterar el orden de las líneas existentes.
- **Reusar `chatTicketEnviarSilencioso(...)`** (el wrapper try/catch + `.catch()` silencioso ya usado
  para el primer broadcast y para el indicador de "escribiendo") para el segundo envío, en vez de un
  `ControlesChat.Send()` directo -- consistente con el requisito ya vigente de que ningún `Send()` de
  este mecanismo muestre un error visible.
- **Mismo payload que el primer broadcast** (`{ desde: window.chatTicketDesde }`) -- el listener no
  necesita distinguir "mensaje nuevo" de "adjuntos listos", ya que en ambos casos la acción es la
  misma (`recargarMensajes()` + el resto de recargas). Alternativa descartada: agregar un flag
  `{ desde, soloAdjuntos: true }` para que el listener evite recargar lo que no cambió -- se descarta
  por complejidad innecesaria: el volumen de mensajes es bajo (uno humano por vez) y las funciones de
  recarga ya son idempotentes y baratas, mismo criterio que la Decisión de `ba-chat-vivo-detalle-ticket`
  (ver `openspec/changes/archive/2026-11-26-ba-chat-vivo-detalle-ticket/design.md`).

## Risks / Trade-offs

- [Dos `recargarMensajes()` seguidos en la pestaña receptora (uno por cada broadcast) duplican las
  consultas a `PROC_GET_HITOS_TICKET_PORTAL`/`PROC_GET_ADJUNTOS_TICKET_PORTAL` y re-renderizan todo el
  chat dos veces en una ventana corta] → aceptado: el volumen es bajo (un mensaje humano por vez,
  nunca un loop) y el re-render ya es idempotente (mismo patrón que la carga inicial). Si en el futuro
  esto se vuelve un problema de performance real, se puede acotar a solo re-ejecutar la parte de
  adjuntos (`PROC_GET_ADJUNTOS_TICKET_PORTAL` + `parchearAdjuntosRenderizados()`) en vez de
  `recargarMensajes()` completo -- fuera de alcance de este change.
- [Si `guardarAdjuntosReclamo()` tarda mucho en subir un adjunto grande, la pestaña receptora puede ver
  el spinner bastante tiempo antes del segundo broadcast] → comportamiento esperado y ya visible hoy
  en la carga inicial cuando el adjunto tarda en resolverse; no es una regresión de este change.
- [Si el segundo `Send()` falla silenciosamente (conexión SignalR caída en ese instante), la pestaña
  receptora se queda con el spinner hasta el próximo F5, igual que el bug original] → mismo riesgo
  residual que ya existe para el primer broadcast (documentado en el requisito "Los Send() de broadcast
  nunca muestran un error visible"); no se introduce un caso nuevo, y un reintento automático queda
  fuera de alcance.

## Migration Plan

Cambio de JS de eventos ya existentes (`enviarMensaje()`/`guardarAdjuntosReclamo()` en
`FORM_SCRIPTS.js`) -- no hay migración de datos. Después del cambio, correr `compilar_y_previsualizar`
en ambos formularios y validar manualmente con dos pestañas/sesiones reales (una por cada lado:
cliente/admin) antes de dar la tarea por terminada. Sin rollback especial más allá de revertir el JS
editado si algo regresiona.
