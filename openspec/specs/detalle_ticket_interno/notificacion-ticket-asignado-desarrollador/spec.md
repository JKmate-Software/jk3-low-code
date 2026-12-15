# notificacion-ticket-asignado-desarrollador Specification

## Purpose

Define cuándo el sistema notifica a un usuario/desarrollador, vía el mecanismo dirigido existente
(`TIPO_NOTIF_TICKET`/`NOTIF_MENSAJE_TICKET`), que un ticket quedó asignado a su nombre.

## Requirements

### Requirement: Notificación al usuario asignado cuando se edita el ticket con un destino nuevo
Cuando `PROC_INS_MEN_TICKET_PORTAL` se invoca con `P_ES_COTIZACION_INTERNA = 0` (o `NULL`) y
`P_COD_USUARIO_DESTINO` informado y distinto del `COD_USUARIO_DESTINO` anterior del ticket (la rama
ya existente que genera el hito "Ticket asignado a <alias>"), el sistema SHALL registrar además una
notificación de tipo "Ticket asignado" (`TIPO_NOTIF_TICKET` nuevo) dirigida a
`COD_USUARIO_DESTINO = P_COD_USUARIO_DESTINO` para el `P_COD_RECLAMO` correspondiente, invocando
`PROC_INS_NOTIF_MSJ_TICKET` en la misma transacción, igual que ya hace `PROC_GRABAR_EVT_TICKETS` para
el tipo "cambio de estado".

#### Scenario: Asignación desde el modal de editar ticket a un desarrollador distinto de quien asigna
- **WHEN** `PROC_INS_MEN_TICKET_PORTAL` se invoca para el ticket `1234` con `P_COD_USUARIO = 34`,
  `P_COD_USUARIO_DESTINO = 501` (distinto del destino anterior) y `P_ES_COTIZACION_INTERNA = 0`
- **THEN** se registra una notificación tipo "Ticket asignado" con `COD_USUARIO_DESTINO = 501` y
  `COD_RECLAMO = 1234`

### Requirement: Notificación al usuario asignado al enviar una cotización interna
Cuando `PROC_INS_MEN_TICKET_PORTAL` se invoca con `P_ES_COTIZACION_INTERNA = 1` y
`P_COD_USUARIO_DESTINO` informado y distinto del `COD_USUARIO_DESTINO` anterior del ticket (rama hoy
sin ningún hito ni notificación de asignación), el sistema SHALL registrar igualmente una
notificación de tipo "Ticket asignado" dirigida a ese usuario, con el mismo criterio y mecanismo que
la rama de edición de ticket.

#### Scenario: Envío de cotización interna a un desarrollador distinto de quien la envía
- **WHEN** `PROC_INS_MEN_TICKET_PORTAL` se invoca para el ticket `1234` con `P_COD_USUARIO = 34`,
  `P_COD_USUARIO_DESTINO = 501` (distinto del destino anterior) y `P_ES_COTIZACION_INTERNA = 1`
- **THEN** se registra una notificación tipo "Ticket asignado" con `COD_USUARIO_DESTINO = 501` y
  `COD_RECLAMO = 1234`

### Requirement: Sin autonotificación cuando el usuario se autoasigna el ticket
Cuando `P_COD_USUARIO_DESTINO` coincide con `P_COD_USUARIO` (el usuario que ejecuta la acción), el
sistema SHALL NOT registrar ninguna notificación de "Ticket asignado", sea cual sea el valor de
`P_ES_COTIZACION_INTERNA`.

#### Scenario: Autoasignación no genera notificación
- **WHEN** `PROC_INS_MEN_TICKET_PORTAL` se invoca con `P_COD_USUARIO_DESTINO` igual a `P_COD_USUARIO`
- **THEN** no se registra ninguna notificación de tipo "Ticket asignado"

### Requirement: Sin duplicados por la misma asignación
El sistema SHALL registrar como máximo una notificación de "Ticket asignado" por cada invocación de
`PROC_INS_MEN_TICKET_PORTAL` que efectivamente cambie el `COD_USUARIO_DESTINO` del ticket -- una
reasignación posterior (nueva invocación con otro `P_COD_USUARIO_DESTINO`) SHALL generar una
notificación nueva e independiente, pero invocar el procedure sin cambiar el destino actual (o sin
informar `P_COD_USUARIO_DESTINO`) SHALL NOT producir ninguna notificación.

#### Scenario: Reasignación del mismo ticket a otro usuario
- **WHEN** el ticket `1234`, ya asignado a `501`, se reasigna a `P_COD_USUARIO_DESTINO = 777`
- **THEN** se registra una notificación nueva de "Ticket asignado" dirigida a `777`, sin duplicar ni
  repetir la notificación ya emitida para `501`

#### Scenario: Invocación sin cambio de destino no genera notificación
- **WHEN** `PROC_INS_MEN_TICKET_PORTAL` se invoca para el ticket `1234` (ya asignado a `501`) con
  `P_COD_USUARIO_DESTINO = 501` (sin cambio) o sin informar `P_COD_USUARIO_DESTINO`
- **THEN** no se registra ninguna notificación de tipo "Ticket asignado"

### Requirement: Texto personalizado con el nombre de quien asigna
El sistema SHALL guardar en `NOTIF_MENSAJE_TICKET.ESTADO_NUEVO` un texto personalizado con el nombre
o alias de quien ejecuta la asignación (`USUARIOS.NOMBRE`, o `USUARIOS.ALIAS` si `NOMBRE` es nulo o
vacío) y el número de ticket, con el formato "<nombre/alias> te asignó el ticket #<COD_RECLAMO>".

#### Scenario: Usuario ejecutor con NOMBRE cargado
- **WHEN** el usuario `34` (`NOMBRE = "Bautista Rodriguez"`) asigna el ticket `1234` a otro usuario
- **THEN** `ESTADO_NUEVO` de la notificación registrada es "Bautista Rodriguez te asignó el ticket
  #1234"

#### Scenario: Usuario ejecutor sin NOMBRE cargado
- **WHEN** el usuario `34` (`NOMBRE` nulo o vacío, `ALIAS = "BROD"`) asigna el ticket `1234` a otro
  usuario
- **THEN** `ESTADO_NUEVO` de la notificación registrada es "BROD te asignó el ticket #1234"

### Requirement: Aviso en vivo al usuario asignado desde el modal de editar ticket
Cuando `BTN_GUARDAR_INFO_CLICK` de `abm/detalleTicketInterno` invoca `PROC_INS_MEN_TICKET_PORTAL`
con `P_COD_USUARIO_DESTINO` informado y distinto de `_usuario.COD_USUARIO` (quien ejecuta la
acción), y la respuesta del webservice indica éxito (`OK = 1`), el sistema SHALL emitir además el
aviso en vivo por el canal SignalR ya existente (`ControlesChat.Send` sobre
`onNotifMsjTicketRecibido_U<P_COD_USUARIO_DESTINO>`), sin esperar a que el usuario asignado
recargue la página (F5).

#### Scenario: Asignación desde el modal de editar ticket a un desarrollador distinto de quien asigna
- **WHEN** el usuario `34` guarda el modal "Editar información" del ticket `1234` asignándolo al
  usuario `501` (distinto de `34`) y `PROC_INS_MEN_TICKET_PORTAL` responde `OK = 1`
- **THEN** se invoca `ControlesChat.Send` sobre el canal `onNotifMsjTicketRecibido_U501`

#### Scenario: Autoasignación desde el modal de editar ticket no dispara aviso en vivo
- **WHEN** el usuario `34` guarda el modal "Editar información" del ticket `1234` asignándoselo a sí
  mismo (`P_COD_USUARIO_DESTINO = 34`)
- **THEN** no se invoca `ControlesChat.Send` sobre ningún canal `onNotifMsjTicketRecibido_U*`

### Requirement: Aviso en vivo al usuario asignado desde el envío de cotización interna
Cuando `enviarCotizacionInterna()` de `abm/detalleTicketInterno` invoca
`PROC_INS_MEN_TICKET_PORTAL` con `P_ES_COTIZACION_INTERNA = 1` y `P_COD_USUARIO_DESTINO` informado
y distinto de `_usuario.COD_USUARIO`, y la respuesta del webservice indica éxito (`OK = 1`), el
sistema SHALL emitir el mismo aviso en vivo que la rama de edición de ticket
(`ControlesChat.Send` sobre `onNotifMsjTicketRecibido_U<P_COD_USUARIO_DESTINO>`).

#### Scenario: Envío de cotización interna a un desarrollador distinto de quien la envía
- **WHEN** el usuario `34` envía una cotización interna del ticket `1234` al usuario `501`
  (distinto de `34`) y `PROC_INS_MEN_TICKET_PORTAL` responde `OK = 1`
- **THEN** se invoca `ControlesChat.Send` sobre el canal `onNotifMsjTicketRecibido_U501`

#### Scenario: Cotización interna dirigida a uno mismo no dispara aviso en vivo
- **WHEN** el usuario `34` envía una cotización interna del ticket `1234` seleccionándose a sí
  mismo como destino (`P_COD_USUARIO_DESTINO = 34`)
- **THEN** no se invoca `ControlesChat.Send` sobre ningún canal `onNotifMsjTicketRecibido_U*`
