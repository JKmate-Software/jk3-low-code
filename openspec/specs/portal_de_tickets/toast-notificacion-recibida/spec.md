# toast-notificacion-recibida Specification

## Purpose

Define el toast `BSNotify` que se dispara en el momento en que llega una notificación propia en vivo
en la Plantilla "Portal de Tickets", en simultáneo con la actualización del badge de la campana, para
que el usuario la note sin tener que abrir la campana.

## Requirements

### Requirement: Toast simultáneo a la actualización del badge
Cuando llega una notificación propia por el canal `onNotifMsjTicketRecibido_U<COD_USUARIO>` (o
`onNotifMsjTicketRecibido_C<COD_CLIENTE>` para sesión de cliente) que ya dispara el refresco del
badge en `reconectarCampanaNotificaciones()` de `plantilla.js`, el sistema SHALL mostrar en
simultáneo un toast `BSNotify` con el contenido de esa notificación puntual, usando el mismo criterio
de texto por `TIPO_NOTIF` que ya arma `cargarListadoDropdownCampana()` para la fila del dropdown.

#### Scenario: Notificación de cambio de estado dispara toast genérico
- **WHEN** llega una notificación con `TIPO_NOTIF` de "cambio de estado" para el ticket #456, con
  `ESTADO_NUEVO = "En proceso"`, por el canal propio del usuario logueado
- **THEN** se muestra un `BSNotify` con el texto "El ticket #456 cambió de estado a En proceso", en
  simultáneo con la actualización del badge de la campana

#### Scenario: Notificación de presupuesto aprobado/rechazado dispara toast coloreado
- **WHEN** llega una notificación de `TIPO_NOTIF` "presupuesto aprobado" (o "rechazado") para un
  ticket del usuario logueado
- **THEN** se muestra un `BSNotify` con `tipo: "success"` (verde) para aprobado, o `tipo: "error"`
  (rojo — no existe variante `"danger"` en `BSNotify`) para rechazado; cualquier otro `TIPO_NOTIF`
  usa el toast neutro (sin color)

### Requirement: Avatar del actor identificado en el toast (mensaje nuevo / ticket asignado / evento agendado)
Cuando la notificación recibida es de `TIPO_NOTIF` "mensaje nuevo", "ticket asignado" o "evento de
ticket agendado" (tipos con una persona real identificada — remitente del mensaje, o quien
asignó/agendó, ya extraído por `notifParsearAsignacionAgendamientoCampana()`), el toast `BSNotify`
SHALL incluir el avatar de esa persona (iniciales + color de fondo), calculado con el mismo criterio
que ya usan `avatarConNombre()`/`getIniciales()` (`misTareas`) y
`notifAvatarRemitente()`/`notifIniciales()` (`notificaciones`): iniciales de hasta 2 palabras del
nombre, sobre un fondo del color `COLOR_PERFIL_JK` de esa persona, o `#3B82F6` si no tiene color de
perfil asignado.
Para `TIPO_NOTIF` "cambio de estado", "cambio de estado/Accion (asignado)" y "presupuesto
aprobado"/"rechazado" (tipos sin ninguna persona real asociada en el payload actual), el toast SHALL
NOT mostrar avatar ni nombre de usuario alguno — el texto queda genérico (ver requirement de toast
simultáneo), sin inventar una persona ni un avatar genérico de reemplazo.

#### Scenario: Mensaje nuevo de un remitente con color de perfil asignado
- **WHEN** llega una notificación de "mensaje nuevo" cuyo remitente es "Bautista Rodriguez" con
  `COLOR_PERFIL_JK = "#FF5722"`
- **THEN** el `BSNotify` muestra el avatar con iniciales "BR" sobre fondo `#FF5722`, junto al texto
  "Nuevo mensaje de Bautista Rodriguez en el ticket #<nro>"

#### Scenario: Mensaje nuevo de un remitente sin color de perfil asignado
- **WHEN** llega una notificación de "mensaje nuevo" cuyo remitente no tiene `COLOR_PERFIL_JK`
- **THEN** el `BSNotify` muestra el avatar con fondo `#3B82F6`

#### Scenario: Ticket asignado o evento agendado con nombre parseable
- **WHEN** llega una notificación de "ticket asignado" cuyo `ESTADO_NUEVO` es "Mariana Gómez te asignó
  el ticket #789"
- **THEN** el `BSNotify` muestra el avatar con iniciales "MG" (color `COLOR_PERFIL_JK` de Mariana
  Gómez si está disponible, o `#3B82F6` por defecto), junto al texto ya armado por
  `notifParsearAsignacionAgendamientoCampana()`

#### Scenario: Cambio de estado o presupuesto aprobado/rechazado no muestran avatar
- **WHEN** llega una notificación de "cambio de estado" (o "presupuesto aprobado"/"rechazado") para
  el ticket #456
- **THEN** el `BSNotify` muestra el texto genérico correspondiente sin ningún avatar ni nombre de
  usuario

#### Scenario: Cambio de estado/Accion del asignado no muestra avatar
- **WHEN** llega una notificación propia `TIPO_NOTIF = 7` ("cambio de estado/Accion del asignado")
  para el ticket #456
- **THEN** el `BSNotify` muestra el texto genérico correspondiente (según la variante de
  `ESTADO_NUEVO`/`ACCION_NUEVA` presente) sin ningún avatar ni nombre de usuario

### Requirement: Sin toast de mensaje nuevo cuando el usuario ya está viendo ese ticket en el chat en vivo
Si la notificación recibida es de "mensaje nuevo" y el ticket de la notificación (`COD_RECLAMO`)
coincide con el ticket actualmente abierto por el usuario en `abm/detalleTicket` o
`abm/detalleTicketInterno`, el toast de esa notificación puntual SHALL NOT dispararse — el badge de
la campana igual se actualiza con normalidad. Esta comparación es contra el estado del ticket ya
cargado en la página (mismo dato que usa el auto-marcado de `notificacion-mensaje-nuevo`, que filtra
`COD_RECLAMO` contra el ticket abierto), nunca un chequeo de presencia de destinatario por SignalR.
Las notificaciones de otro `TIPO_NOTIF` (cambio de estado, presupuesto aprobado/rechazado, ticket
asignado, evento agendado) SHALL disparar el toast normalmente aunque el usuario esté viendo ese
mismo ticket — solo se suprime el toast de mensaje nuevo redundante con el chat que ya está en
pantalla.

#### Scenario: Usuario viendo el mismo ticket del mensaje nuevo
- **WHEN** el usuario tiene abierto `abm/detalleTicket` del ticket #456 y llega una notificación
  propia de "mensaje nuevo" con `COD_RECLAMO = 456`
- **THEN** el badge de la campana se actualiza pero el `BSNotify` de esa notificación no se muestra

#### Scenario: Usuario viendo otro ticket distinto
- **WHEN** el usuario tiene abierto `abm/detalleTicketInterno` del ticket #789 y llega una
  notificación propia de "mensaje nuevo" con `COD_RECLAMO = 456`
- **THEN** se muestra el `BSNotify` de la notificación del ticket #456 con normalidad

#### Scenario: Usuario viendo el mismo ticket pero la notificación es de otro tipo
- **WHEN** el usuario tiene abierto `abm/detalleTicket` del ticket #456 y llega una notificación
  propia de "cambio de estado" con `COD_RECLAMO = 456`
- **THEN** se muestra el `BSNotify` del cambio de estado con normalidad, sin suprimirse

#### Scenario: Usuario sin ningún ticket abierto
- **WHEN** el usuario está en `abm/misTickets` (sin ningún detalle de ticket abierto) y llega una
  notificación propia de "mensaje nuevo"
- **THEN** se muestra el `BSNotify` de esa notificación con normalidad

### Requirement: Botón de acceso directo al ticket en el toast
Todo toast `BSNotify` disparado por este change (cualquier `TIPO_NOTIF`) SHALL mostrar, a la
DERECHA del contenido, un botón con el ícono `icon-corner-down-left` (sin subrayado) que al hacer
click navega al ticket correspondiente (`COD_RECLAMO` de esa notificación), con el mismo criterio de
resolución de ruta que ya usa `urlTicketNotifCampana()`/el link del dropdown de la campana
(`detalleTicketInterno` si `_usuario.DE_CREAR`, `detalleTicket` en caso contrario).

#### Scenario: Click en el botón del toast de mensaje nuevo
- **WHEN** el usuario hace click en el botón derecho de un toast de "mensaje nuevo" del ticket #789
- **THEN** el sistema navega al detalle de ese ticket (`detalleTicket` o `detalleTicketInterno` según
  el tipo de sesión)

#### Scenario: Click en el botón de un toast genérico (sin avatar)
- **WHEN** el usuario hace click en el botón derecho de un toast de "cambio de estado" del ticket
  #456
- **THEN** el sistema navega al detalle de ese ticket igual que en cualquier otro tipo de toast

### Requirement: Layout del toast — contenido a la izquierda, botón a la derecha
El toast `BSNotify` SHALL organizar su contenido así: el botón de acceso al ticket a la DERECHA (sin
subrayado); todo el resto del contenido va a la IZQUIERDA. Cuando la notificación tiene avatar
(mensaje nuevo, ticket asignado, evento agendado), el avatar y el texto del mensaje SHALL ubicarse en
la MISMA fila, alineados a la izquierda. Cuando la notificación no tiene avatar (cambio de estado,
presupuesto aprobado/rechazado), el texto del mensaje SHALL ocupar el espacio restante, alineado a la
izquierda (sin columna de avatar).

#### Scenario: Toast con avatar (mensaje nuevo)
- **WHEN** se dispara el toast de una notificación de "mensaje nuevo"
- **THEN** el toast muestra el avatar del remitente junto con el texto ("Nuevo mensaje de <nombre> en
  el ticket #<nro>") en la misma fila a la izquierda, y el botón de ticket a la derecha

#### Scenario: Toast sin avatar (cambio de estado)
- **WHEN** se dispara el toast de una notificación de "cambio de estado"
- **THEN** el toast muestra el texto genérico a la izquierda y el botón de ticket a la derecha, sin
  ningún espacio de avatar
