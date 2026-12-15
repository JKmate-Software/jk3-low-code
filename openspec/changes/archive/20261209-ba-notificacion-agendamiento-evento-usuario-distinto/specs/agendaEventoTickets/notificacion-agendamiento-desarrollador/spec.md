## ADDED Requirements

### Requirement: Aviso en vivo al dueño de la agenda sin necesidad de refrescar
Cuando `PROC_GRABAR_EVT_TICKETS` registra la notificación de "Evento de ticket agendado" (ver
Requirement: Notificación al dueño de la agenda cuando otro usuario le agenda un evento de ticket),
el SP SHALL devolver `HUBO_NOTIF_AGENDA = 1` y `COD_USUARIO_NOTIF_AGENDA` con el `COD_USUARIO` del
dueño de la agenda destino. Cuando no corresponde registrar la notificación (autoagendamiento,
`P_COD_USUARIO_ACTOR` no informado, o `COD_RECLAMO` nulo), el SP SHALL devolver `HUBO_NOTIF_AGENDA =
0` y `COD_USUARIO_NOTIF_AGENDA` nulo.

El JS de `abm/agendaEventoTickets` (handler de `#btnGuardarEvento`, tras un alta exitosa vía
`PROC_GRABAR_EVT_TICKETS`) SHALL, cuando `HUBO_NOTIF_AGENDA === 1`, emitir
`ControlesChat.Send("U" + COD_USUARIO_NOTIF_AGENDA, "", "onNotifMsjTicketRecibido_U" +
COD_USUARIO_NOTIF_AGENDA)` -- mismo patrón try/catch que ya usa para el canal de cliente
(`"C" + COD_CLIENTE_NOTIF`) -- de modo que el badge de campana del usuario destino (ver
`portal_de_tickets/campana-notificaciones`) se actualice en vivo y se dispare el BSNotify de alarma,
sin necesidad de que ese usuario refresque la página.

#### Scenario: Agendamiento a nombre de otro usuario dispara el aviso en vivo
- **WHEN** el usuario `34` agenda un evento nuevo para el ticket `1234` en la agenda del usuario `501`
  y `PROC_GRABAR_EVT_TICKETS` devuelve `HUBO_NOTIF_AGENDA = 1` y `COD_USUARIO_NOTIF_AGENDA = 501`
- **THEN** el JS emite `ControlesChat.Send("U501", "", "onNotifMsjTicketRecibido_U501")`

#### Scenario: Autoagendamiento no dispara ningún aviso en vivo
- **WHEN** el usuario `501` agenda un evento en su propia agenda y `PROC_GRABAR_EVT_TICKETS` devuelve
  `HUBO_NOTIF_AGENDA = 0`
- **THEN** el JS no emite ningún `ControlesChat.Send` para el canal de usuario

#### Scenario: Editar un evento existente no dispara el aviso en vivo
- **WHEN** se edita un evento ya existente mediante `PROC_MODIFICAR_EVT_TICKETS`
- **THEN** no se evalúa ni se emite ningún `ControlesChat.Send` asociado a esta notificación (ese
  procedure no participa de este flujo)

#### Scenario: Destinatario desconectado no rompe el guardado del evento
- **WHEN** `ControlesChat.Send("U501", ...)` falla porque el usuario `501` no tiene una conexión
  SignalR activa
- **THEN** el error se captura (try/catch) sin mostrar alerta nativa ni interrumpir el flujo de
  guardado -- el evento y la notificación ya quedaron grabados igual
