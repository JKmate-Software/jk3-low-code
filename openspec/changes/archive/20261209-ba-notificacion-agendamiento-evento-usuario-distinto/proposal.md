**Tarea JKmate:** #7135 -- Notificacion de agendamiento a otro usuario no llega en vivo ni se muestra completa en la campanita

## Why

Cuando un usuario agenda un evento de ticket en la agenda de otro usuario, el dueño de esa agenda
no se entera en vivo: el badge de la campana no se actualiza ni se dispara el aviso de alarma hasta
que refresca la página (F5). La notificación en sí (fila en el dropdown, tipo "Evento de ticket
agendado", texto y link al ticket) ya existe y funciona -- lo que falta es únicamente el empuje en
vivo por socket, igual al que ya tiene el aviso de cambio de estado al cliente.

Nota: la descripción original de la tarea (#7135) asumía que faltaba crear el tipo de notificación,
el insert en `NOTIF_MENSAJE_TICKET` y el render en el dropdown. Verificando el código real
(`PROC_GRABAR_EVT_TICKETS`, spec `agendaEventoTickets/notificacion-agendamiento-desarrollador` y
`portal_de_tickets/campana-notificaciones`) se confirmó que ese trabajo ya está implementado
(`TIPO_NOTIF_TICKET = 6`, texto "`<nombre> te agendó el ticket #<cod>`", render con nombre en
negrita y ticket como link). El gap real, confirmado leyendo el DDL del SP, es más acotado: el SP no
devuelve ningún dato que le permita al JS llamador saber a quién avisar por socket (no hay un
equivalente a `COD_CLIENTE_NOTIF`/`HUBO_CAMBIO_ESTADO` para el caso de agenda), así que el JS nunca
dispara `ControlesChat.Send("U"+...)`.

## What Changes

- `PROC_GRABAR_EVT_TICKETS` agrega dos parámetros de salida nuevos, análogos a los que ya expone
  para el caso del cliente (`HUBO_CAMBIO_ESTADO`/`COD_CLIENTE_NOTIF`): `HUBO_NOTIF_AGENDA` (1 si
  insertó la notificación "Evento de ticket agendado") y `COD_USUARIO_NOTIF_AGENDA` (el
  `COD_USUARIO` destino, mismo valor que ya resuelve internamente como `V_COD_USUARIO_AGENDA`).
- En `eventos/170421186-FORM_SCRIPTS.js` (handler de `#btnGuardarEvento`), tras un alta exitosa
  (`guardarEvento` sin `_cod_evento_editar`), si `HUBO_NOTIF_AGENDA === 1` se dispara
  `ControlesChat.Send("U" + COD_USUARIO_NOTIF_AGENDA, "", "onNotifMsjTicketRecibido_U" + COD_USUARIO_NOTIF_AGENDA)`,
  mismo patrón try/catch que el bloque existente para el cliente.
- Sin cambios en `PROC_MODIFICAR_EVT_TICKETS` (edición de un evento existente no dispara esta
  notificación, ver requerimiento de "sin duplicados" ya vigente en el spec).

## Capabilities

### Modified Capabilities
- `agendaEventoTickets/notificacion-agendamiento-desarrollador`: agrega el requerimiento de que el
  dueño de la agenda reciba el aviso en vivo (badge + BSNotify de alarma) sin necesidad de refrescar,
  vía el mismo mecanismo de socket que ya usa la notificación de cambio de estado al cliente.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421186-agendaEventoTickets/eventos/170421186-FORM_SCRIPTS.js`
  (función `guardarEvento` y handler de `#btnGuardarEvento`, línea ~602-700). No requiere cambios de
  estructura (controles/columnas) vía tools MCP, solo edición directa del `.js` de un evento ya
  existente -- igual se debe correr `compilar_y_previsualizar` después.
- **Tools MCP**: ninguna (no hay controles/eventos nuevos a crear).
- **Cambios de BD**: `ALTER PROCEDURE PROC_GRABAR_EVT_TICKETS` para agregar los dos parámetros de
  salida nuevos (`HUBO_NOTIF_AGENDA`, `COD_USUARIO_NOTIF_AGENDA`). Script a escribir en
  `db-scripts/agendaEventoTickets/pendientes/` y ejecutar solo con confirmación explícita del
  desarrollador.
- **Consumidores de `PROC_GRABAR_EVT_TICKETS`** (verificado con `JKMT_DONDE_SE_USA`): un único
  consumidor, el propio `abm/agendaEventoTickets` (`FORM_SCRIPTS`). Riesgo **BAJO** -- se agregan
  columnas de salida nuevas, no se modifica ninguna firma ni campo existente.
- **Dependencias nuevas**: ninguna (`ControlesChat` ya está en uso en el mismo archivo).
