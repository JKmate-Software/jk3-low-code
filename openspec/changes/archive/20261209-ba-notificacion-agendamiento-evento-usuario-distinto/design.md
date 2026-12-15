## Context

Ver proposal.md - Why. `PROC_GRABAR_EVT_TICKETS` ya resuelve internamente (variable local
`V_COD_USUARIO_AGENDA`) a quién corresponde notificar y ya inserta la fila en
`NOTIF_MENSAJE_TICKET` (`TIPO_NOTIF = 6`) cuando aplica -- esa resolución nunca sale del SP hoy. El
JS llamador (`170421186-FORM_SCRIPTS.js`) solo recibe `RESULTADO`, `MENSAJE_ERROR`,
`COD_EVENTO_RESULTADO`, `HUBO_CAMBIO_ESTADO` y `COD_CLIENTE_NOTIF` -- nada que le permita saber si
corresponde avisar por socket al dueño de la agenda, ni a quién.

## Goals / Non-Goals

**Goals:**
- Que el JS pueda disparar `ControlesChat.Send` hacia el usuario correcto sin reimplementar en JS la
  lógica de "quién es el dueño de la agenda y corresponde notificarlo" que el SP ya resuelve.

**Non-Goals:**
- No se toca el mecanismo de `ControlesChat`/`plantilla.js` en sí (reconexión, hub 1 a 1, badge) --
  ya está cubierto por `portal_de_tickets/campana-notificaciones` y funciona para cualquier canal
  `onNotifMsjTicketRecibido_U<COD_USUARIO>`, incluido este.
- No se toca `PROC_MODIFICAR_EVT_TICKETS` ni el flujo de edición de eventos.

## Decisions

**Agregar dos parámetros de salida al SP (`HUBO_NOTIF_AGENDA`, `COD_USUARIO_NOTIF_AGENDA`) en vez de
que el JS resuelva el destinatario por su cuenta.**

Alternativa descartada: que el JS compare `datos.codUsuarioPrincipal` (dueño de la agenda
seleccionada en el formulario) contra `_usuario.COD_USUARIO` (actor) para decidir si notificar, sin
tocar el SP. Se descarta porque duplicaría en JS una regla de negocio que ya vive en el SP (incluida
la resolución de `COD_USUARIO_AGENDA` vía `USUARIOS.COD_AGENDA_EVENTO`, que no es 1:1 trivial con
`codUsuarioPrincipal` del formulario -- ver `V_COD_USUARIO_AGENDA` en el DDL) y el JS podría disparar
el socket en casos donde el SP decidió no insertar la notificación (por ejemplo `COD_RECLAMO` nulo),
dejando un aviso "fantasma" sin respaldo en `NOTIF_MENSAJE_TICKET`. Devolver el resultado ya decidido
por el SP mantiene una sola fuente de verdad, igual patrón que `HUBO_CAMBIO_ESTADO`/`COD_CLIENTE_NOTIF`
para el caso del cliente.

**Nombrar los parámetros nuevos en paralelo a los existentes del mismo SP**, no reusar
`HUBO_CAMBIO_ESTADO`/`COD_CLIENTE_NOTIF` con una semántica doble. Son conceptualmente dos avisos
independientes (cliente por cambio de estado vs. usuario por agendamiento) que pueden darse juntos o
por separado en la misma llamada -- forzarlos a compartir parámetros rompería esa independencia.

## Risks / Trade-offs

- [El script de `ALTER PROCEDURE` requiere confirmación y ejecución manual del desarrollador antes
  de poder probar el flujo end-to-end] → Documentado en proposal.md - Impact; el script queda en
  `db-scripts/agendaEventoTickets/pendientes/` hasta esa confirmación, siguiendo el protocolo del
  repo.
- [`ControlesChat.Send` lanza una excepción si el destinatario no tiene conexión SignalR activa] →
  Ya mitigado con el mismo patrón try/catch que usa el bloque existente para el cliente; no es un
  caso nuevo a resolver, solo a replicar.
