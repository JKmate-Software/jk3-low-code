## Context

Ver `proposal.md` -- Why. El mecanismo de entrega en vivo (`ControlesChat.Send`/`ReSend` sobre
`onNotifMsjTicketRecibido_U<COD_USUARIO>`, consumido por `inicializarCampanaNotificaciones()` /
`window.alRecibirNotificacionPropia` en `plantilla.js`) ya es completamente genérico a cualquier
`TIPO_NOTIF` -- no distingue "Ticket asignado" de "mensaje nuevo" o "cambio de estado". El gap
confirmado por lectura directa de código es exclusivamente que los dos handlers de
`abm/detalleTicketInterno` que asignan un usuario nunca invocan ese canal, a diferencia de
`notificarMensajeNuevoAUsuario()` y `notificarPresupuestoAlAsignado()` (mismo archivo), que sí lo
hacen tras su respectivo insert.

`PROC_INS_MEN_TICKET_PORTAL` no expone en su `RETURNS` si la asignación efectivamente cambió el
`COD_USUARIO_DESTINO` (solo `OK`/`ERROR_MSG`/`COD_MENSAJE_CLIENTE`) -- la condición "destino
distinto del anterior" solo la evalúa el procedure internamente para decidir si insertar la fila en
`NOTIF_MENSAJE_TICKET`. El cliente no tiene forma de leer ese resultado booleano del webservice.

## Goals / Non-Goals

**Goals:**
- Disparar el aviso en vivo únicamente cuando hay evidencia razonable, del lado del cliente, de que
  la asignación fue real (usuario destino informado y distinto de quien ejecuta la acción).

**Non-Goals:**
- No se agrega ningún parámetro/campo de salida nuevo a `PROC_INS_MEN_TICKET_PORTAL` para exponer
  "hubo cambio de destino" -- agregar una columna a `RETURNS` es cambio de firma de un procedure con
  múltiples llamadores (ver `Impact` de `proposal.md`), desproporcionado para evitar, en el peor
  caso, un refresco de campana redundante (no una notificación falsa: el servidor sigue siendo la
  única fuente de verdad de qué se inserta en `NOTIF_MENSAJE_TICKET`).
- No se rediseña `ControlesChat` ni la campanita/grilla de notificaciones (ya genéricos).

## Decisions

### Condición cliente para disparar el aviso: comparar contra el valor previo en `estadoActual`, no solo contra el actor

Ambos handlers ya tienen disponible, antes de guardar, el valor previo de la asignación
(`estadoActual.codUsuarioAsignado`, poblado en `FORM_ONLOAD`/`recargarInfoTicket()`). Se dispara el
aviso en vivo solo si:
1. El usuario destino nuevo está informado, y
2. Es distinto de `_usuario.COD_USUARIO` (quien ejecuta la acción -- autoasignación nunca notifica,
   igual que ya hace el servidor), y
3. Es distinto del `estadoActual.codUsuarioAsignado` previo a la acción (replica la condición
   "destino distinto del anterior" que ya evalúa `PROC_INS_MEN_TICKET_PORTAL` server-side).

**Alternativa descartada**: disparar el aviso siempre que el destino nuevo sea distinto del actor,
sin comparar contra el valor previo. Se descarta porque generaría un refresco de campana/badge
redundante en el usuario destino cada vez que se reguarda el modal sin cambiar la asignación (ej.
editar solo la prioridad), sin que el servidor haya insertado ninguna notificación nueva -- UX
confusa sin beneficio.

Para `enviarCotizacionInterna()`, que hoy no lee ningún "destino anterior" (la cotización interna no
tiene un concepto de reasignación, siempre es una asignación nueva al enviarse), la condición (3) no
aplica -- solo (1) y (2), igual que ya usa el servidor para esa rama (`P_ES_COTIZACION_INTERNA = 1`
nunca tenía hito previo).

### Reusar `enviarNotificacionSocketSilenciosa()`, no un helper nuevo

Ambos call sites agregan una línea `enviarNotificacionSocketSilenciosa("U" + <destino>,
"onNotifMsjTicketRecibido_U" + <destino>)` dentro del callback de éxito, en el mismo archivo donde
ya existe esa función (usada por `notificarMensajeNuevoAUsuario`/`notificarPresupuestoAlAsignado`).
No se extrae a una función compartida nueva tipo `notificarAsignacionAUsuario()` porque las dos
condiciones de disparo difieren levemente (ver Decisión anterior) y cada call site ya tiene el dato
que necesita en su propio scope -- una abstracción compartida de dos líneas no reduce complejidad
real.

## Risks / Trade-offs

- [Riesgo] Condición de carrera entre `estadoActual.codUsuarioAsignado` (leído en memoria antes de
  abrir el modal) y el valor real en BD, si otro admin reasigna el mismo ticket concurrentemente →
  Mitigación: mismo riesgo que ya acepta el servidor para decidir el insert (no es nuevo ni se
  agrava por este change); en el peor caso se omite un aviso en vivo puntual, pero la notificación
  igual queda insertada y visible al refrescar/entrar al ticket (comportamiento ya existente desde
  `ba-notificaciones-asignacion-agendamiento-ticket`).
- [Riesgo] `ControlesChat.Send` dispara un `alert()` nativo si el destinatario no tiene conexión
  activa -- ya mitigado globalmente por `plantilla.js` (ver `proposal.md` de la tarea #7135), no
  requiere manejo adicional acá.

## Migration Plan

No aplica -- no hay cambios de esquema ni de datos. Es edición directa de dos eventos `.js` ya
existentes; se verifica con `compilar_y_previsualizar` y prueba manual en vivo (dos pestañas/
sesiones) antes de dar la tarea por cerrada.
