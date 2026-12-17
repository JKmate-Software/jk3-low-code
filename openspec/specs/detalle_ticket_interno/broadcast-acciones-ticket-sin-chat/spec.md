# detalle_ticket_interno / broadcast-acciones-ticket-sin-chat Specification

## Purpose

Define cómo `abm/detalleTicketInterno` reacciona en vivo, sin recargar la página, a acciones sobre
el ticket que hoy solo refrescan localmente (editar info, vincular tarea, cotización interna,
presupuesto, agenda), mediante un canal de broadcast SignalR genérico por ticket, independiente del
canal usado para el chat.

## Requirements

### Requirement: Canal de broadcast genérico por tipo de acción
`abm/detalleTicketInterno` SHALL suscribirse, en el `onLoad`, por `ControlesChat.ReSend` al canal
broadcast `onTicketActualizadoRecibido_<codReclamo>` (canal nuevo e independiente de
`onMensajeTicketRecibido_<codReclamo>`, usado solo por el chat — ver capability
`chat-en-vivo-mensajes`). El payload de cada mensaje de este canal SHALL incluir `desde` (misma
identidad que usa el canal de chat, `"U" + COD_USUARIO`) y `tipo`, con uno de los valores: `INFO`,
`TAREA`, `COTIZACION_INTERNA`, `PRESUPUESTO`, `AGENDA`.

Al recibir en ese canal un mensaje cuyo `desde` no coincide con la identidad propia, el formulario
SHALL despachar según `tipo` a los recargadores puntuales de esa acción, sin ejecutar los de otros
tipos (los mismos recargadores que ya corre la sesión local al completar esa acción con éxito):
- `INFO` → `recargarInfoTicket()` y `recargarMensajes()` (un cambio de `ESTADO`/Accion inserta un
  hito "Estado cambiado de X a Y" en el historial, que `recargarMensajes()` trae)
- `TAREA` → `recargarTareas()`
- `COTIZACION_INTERNA` → recarga del panel de cotizaciones internas (mismo renderizado que usa
  `recargarMensajes()` hoy para ese panel, ver capability `panel-cotizaciones-internas`) y
  `recargarInfoTicket()` (cargar una cotización interna puede reasignar el ticket a otro usuario)
- `PRESUPUESTO` → `recargarPresupuesto()`, `recargarInfoTicket()` y `recargarMensajes()`
  (asociar/editar un presupuesto puede cambiar el `ESTADO` del ticket, insertando un hito)
- `AGENDA` → `recargarInformacionAgenda()`, `recargarInfoTicket()` y `recargarMensajes()` (agendar
  puede cambiar el `ESTADO` del ticket, insertando un hito)

Un mensaje con `desde` igual a la identidad propia (eco del propio emisor) SHALL ignorarse, con el
mismo criterio que ya aplica al canal de chat.

#### Scenario: Otra sesión edita la información del ticket
- **WHEN** una sesión de `abm/detalleTicketInterno` sobre el ticket `N` tiene el panel de información
  visible y OTRA sesión (misma u otra identidad) guarda cambios de información del ticket en ese
  mismo ticket vía `BTN_GUARDAR_INFO_CLICK`
- **THEN** la primera sesión ejecuta `recargarInfoTicket()` y `recargarMensajes()` sin recargar la
  página, y no ejecuta `recargarTareas()`, `recargarPresupuesto()` ni los demás recargadores de
  este canal

#### Scenario: Otra sesión vincula una tarea
- **WHEN** una sesión tiene el ticket `N` abierto y otra sesión vincula o crea una tarea asociada
  desde `detalleTicketInterno`
- **THEN** la primera sesión ejecuta `recargarTareas()` sin recargar la página

#### Scenario: Otra sesión carga una cotización interna
- **WHEN** una sesión tiene el ticket `N` abierto y otra sesión da de alta una cotización interna
- **THEN** la primera sesión refresca el panel de cotizaciones internas y ejecuta
  `recargarInfoTicket()`, sin recargar la página

#### Scenario: Otra sesión asocia o edita un presupuesto
- **WHEN** una sesión tiene el ticket `N` abierto y otra sesión asocia o edita un presupuesto
- **THEN** la primera sesión ejecuta `recargarPresupuesto()`, `recargarInfoTicket()` y
  `recargarMensajes()`, sin recargar la página

#### Scenario: Otra sesión agenda un usuario
- **WHEN** una sesión tiene el ticket `N` abierto y otra sesión agenda un usuario sobre ese ticket
- **THEN** la primera sesión ejecuta `recargarInformacionAgenda()`, `recargarInfoTicket()` y
  `recargarMensajes()`, sin recargar la página

#### Scenario: Eco del propio emisor
- **WHEN** la propia sesión dispara uno de estos broadcasts y lo recibe de vuelta por el canal
- **THEN** la sesión no vuelve a ejecutar el recargador correspondiente (ya tiene el dato local)

### Requirement: Disparo del broadcast en cada punto de entrada
Cada acción que hoy solo refresca localmente SHALL emitir, al completarse con éxito, un broadcast
silencioso (`ControlesChat.Send("", payload, "onTicketActualizadoRecibido_<codReclamo>")`) con el
`tipo` correspondiente, usando el mismo wrapper silencioso (try/catch + `.catch()`, sin `BSAlert`)
que ya envuelve los `Send()` del canal de chat (ver capability `chat-en-vivo-mensajes`, último
requirement).

#### Scenario: Guardar información del ticket dispara el broadcast
- **WHEN** `BTN_GUARDAR_INFO_CLICK` guarda exitosamente los cambios de información del ticket
- **THEN** se emite un broadcast con `tipo: INFO` sobre `onTicketActualizadoRecibido_<codReclamo>`
  de ese ticket

#### Scenario: Vincular tarea dispara el broadcast
- **WHEN** `BTN_CONFIRMAR_VINCULAR_TAREA_CLICK` o `BTN_GUARDAR_VINCULAR_TAREA_NUEVA_CLICK` vinculan
  o crean una tarea asociada exitosamente
- **THEN** se emite un broadcast con `tipo: TAREA`

#### Scenario: Falla silenciosa del envío
- **WHEN** el `ControlesChat.Send()` de cualquiera de estos disparos falla (ej. SignalR no conectado
  todavía)
- **THEN** no se muestra ningún `BSAlert`/aviso visible al usuario y el resto del callback de éxito
  de la acción (guardado, vinculación, etc.) sigue ejecutándose igual

### Requirement: Disparo desde abm/emisioncomprobantev2 al guardar un presupuesto
El formulario `abm/emisioncomprobantev2`, al guardar exitosamente un comprobante/presupuesto
asociado a un ticket, SHALL emitir el broadcast (`tipo: PRESUPUESTO`) sobre
`onTicketActualizadoRecibido_<codReclamo>` del ticket (`cod_reclamo` recibido por querystring),
aunque ese formulario no tenga el detalle del ticket abierto.

#### Scenario: Guardar un presupuesto desde emisioncomprobantev2 refresca detalleTicketInterno
- **WHEN** se guarda exitosamente un presupuesto para el ticket `N` desde `abm/emisioncomprobantev2`
- **THEN** cualquier sesión con `abm/detalleTicketInterno` o `abm/detalleTicket` abierta sobre el
  ticket `N` ejecuta `recargarPresupuesto()` sin recargar la página

### Requirement: Disparo desde abm/agendaEventoTickets al agendar un usuario
El formulario `abm/agendaEventoTickets`, al guardar exitosamente un evento de agenda sobre un
ticket, SHALL emitir el broadcast (`tipo: AGENDA`) sobre `onTicketActualizadoRecibido_<codReclamo>`
del ticket (`nroTicket` recibido por querystring), aunque ese formulario no tenga el detalle del
ticket abierto.

#### Scenario: Agendar un usuario desde agendaEventoTickets refresca detalleTicketInterno
- **WHEN** se agenda exitosamente un usuario para el ticket `N` desde `abm/agendaEventoTickets`
- **THEN** cualquier sesión con `abm/detalleTicketInterno` o `abm/detalleTicket` abierta sobre el
  ticket `N` ejecuta `recargarInformacionAgenda()` sin recargar la página

### Requirement: Disparo desde abm/misTareas al vincular una tarea
El formulario `abm/misTareas`, al vincular o asignar una tarea a un ticket desde el modal
`#modal-agregar-tarea`, SHALL emitir el mismo broadcast (`tipo: TAREA`) sobre
`onTicketActualizadoRecibido_<codReclamo>` del ticket vinculado, aunque ese formulario no tenga el
detalle del ticket abierto.

#### Scenario: Asignar una tarea desde misTareas refresca detalleTicketInterno
- **WHEN** un usuario vincula/asigna una tarea a un ticket `N` desde `abm/misTareas` >
  `#modal-agregar-tarea`, y otra sesión tiene `abm/detalleTicketInterno` abierto sobre el ticket `N`
- **THEN** esa sesión ejecuta `recargarTareas()` sin recargar la página
