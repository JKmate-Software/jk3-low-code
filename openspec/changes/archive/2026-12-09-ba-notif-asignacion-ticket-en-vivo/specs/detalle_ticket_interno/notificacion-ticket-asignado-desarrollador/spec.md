## ADDED Requirements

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
