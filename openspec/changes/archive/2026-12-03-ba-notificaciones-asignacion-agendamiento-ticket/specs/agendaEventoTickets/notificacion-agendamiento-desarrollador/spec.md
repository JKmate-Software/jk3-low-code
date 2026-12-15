## Purpose

Define cuándo el sistema notifica a un usuario/desarrollador, vía el mecanismo dirigido existente
(`TIPO_NOTIF_TICKET`/`NOTIF_MENSAJE_TICKET`), que otro usuario le agendó un evento de ticket a su
nombre desde `abm/agendaEventoTickets`.

## ADDED Requirements

### Requirement: Notificación al dueño de la agenda cuando otro usuario le agenda un evento de ticket
Cuando `PROC_GRABAR_EVT_TICKETS` graba exitosamente un evento nuevo en `EVENTOS` con `COD_AGENDA`
perteneciente a un usuario (resuelto vía `USUARIOS.COD_AGENDA_EVENTO`) distinto del usuario que
ejecuta la acción (parámetro `P_COD_USUARIO_ACTOR`, el usuario logueado real -- NO
`EVENTOS.COD_USUARIO_CREADOR`, que representa al dueño de la agenda principal seleccionada y no a
quien ejecuta la acción), el sistema SHALL registrar una notificación de tipo "Evento de ticket
agendado" (`TIPO_NOTIF_TICKET` nuevo) dirigida a ese usuario dueño de la agenda, para el
`COD_RECLAMO` del evento, invocando `PROC_INS_NOTIF_MSJ_TICKET` en la misma transacción -- igual
mecanismo que ya usa este mismo procedure para la notificación de "cambio de estado". Si
`P_COD_USUARIO_ACTOR` no viene informado, el sistema SHALL NOT registrar la notificación (no hay
forma confiable de detectar autoagendamiento sin ese dato).

#### Scenario: Agendamiento a nombre de otro usuario
- **WHEN** el usuario `34` agenda un evento para el ticket `1234` en una agenda (`COD_AGENDA`)
  cuyo dueño es el usuario `501`
- **THEN** se registra una notificación tipo "Evento de ticket agendado" con destino el usuario `501`
  y `COD_RECLAMO = 1234`

### Requirement: Sin autonotificación cuando el usuario se autoagenda el ticket
Cuando el usuario dueño de la agenda (`COD_AGENDA`) coincide con `P_COD_USUARIO_ACTOR`, el sistema
SHALL NOT registrar ninguna notificación de "Evento de ticket agendado".

#### Scenario: Autoagendamiento no genera notificación
- **WHEN** el usuario `501` agenda un evento de ticket en su propia agenda
- **THEN** no se registra ninguna notificación de tipo "Evento de ticket agendado"

### Requirement: Sin duplicados por el mismo agendamiento
El sistema SHALL registrar como máximo una notificación de "Evento de ticket agendado" por cada
evento nuevo insertado en `EVENTOS` vía `PROC_GRABAR_EVT_TICKETS` -- modificar un evento ya existente
(`PROC_MODIFICAR_EVT_TICKETS`) SHALL NOT volver a disparar esta notificación.

#### Scenario: Modificar un evento ya agendado no reenvía la notificación
- **WHEN** se edita un evento de ticket ya existente mediante `PROC_MODIFICAR_EVT_TICKETS`, sin
  cambiar el `COD_AGENDA`
- **THEN** no se registra ninguna notificación adicional de "Evento de ticket agendado"

### Requirement: Texto personalizado con el nombre de quien agenda
El sistema SHALL guardar en `NOTIF_MENSAJE_TICKET.ESTADO_NUEVO` un texto personalizado con el nombre
o alias de quien agenda el evento (`USUARIOS.NOMBRE`, o `USUARIOS.ALIAS` si `NOMBRE` es nulo o
vacío, del usuario `P_COD_USUARIO_ACTOR`) y el número de ticket, con el formato
"<nombre/alias> te agendó el ticket #<COD_RECLAMO>".

#### Scenario: Usuario creador con NOMBRE cargado
- **WHEN** el usuario `34` (`NOMBRE = "Bautista Rodriguez"`) agenda un evento para el ticket `1234`
  en una agenda de otro usuario
- **THEN** `ESTADO_NUEVO` de la notificación registrada es "Bautista Rodriguez te agendó el ticket
  #1234"

#### Scenario: Usuario creador sin NOMBRE cargado
- **WHEN** el usuario `34` (`NOMBRE` nulo o vacío, `ALIAS = "BROD"`) agenda un evento para el ticket
  `1234` en una agenda de otro usuario
- **THEN** `ESTADO_NUEVO` de la notificación registrada es "BROD te agendó el ticket #1234"
