# campana-notificaciones Specification

## Purpose

Define el ícono de campana de notificaciones en el top bar de la plantilla "Portal de Tickets":
visibilidad, conteo de pendientes y navegación, disponible para cualquier usuario logueado.

## Requirements

### Requirement: Campana visible para cualquier usuario logueado
La plantilla SHALL mostrar el ícono de campana en el top bar para cualquier usuario logueado
(`_usuario.COD_USUARIO` informado), sin condicionarlo a ningún `COD_USUARIO` puntual.

#### Scenario: Usuario de prueba
- **WHEN** la plantilla carga con `_usuario.COD_USUARIO = 34`
- **THEN** el ícono de campana aparece en el top bar

#### Scenario: Usuario distinto
- **WHEN** la plantilla carga con `_usuario.COD_USUARIO = 501`
- **THEN** el ícono de campana aparece en el top bar

### Requirement: Badge con el conteo real de pendientes del usuario actual, persistente entre refrescos
Al cargar la plantilla, SHALL consultarse `PROC_GET_CANT_NOTIF_MSJ_TICKET` con
`P_COD_USUARIO = _usuario.COD_USUARIO` y, si la sesión es de cliente (`_usuario.COD_CLIENTE`
informado), también `P_COD_CLIENTE = _usuario.COD_CLIENTE`. Si el conteo devuelto es mayor a 0,
SHALL mostrarse un badge con ese número exacto sobre la campana; si es 0, el badge SHALL NOT
mostrarse. El mismo conteo SHALL actualizarse en vivo al recibir una notificación nueva por
`ControlesChat.ReSend` en el canal `onNotifMsjTicketRecibido_U<COD_USUARIO>` (y, si aplica,
`onNotifMsjTicketRecibido_C<COD_CLIENTE>`) del usuario/cliente de la sesión actual, consultando de
nuevo el webservice de conteo, sin esperar a un refresh de página. Dado que el hub de SignalR usado
por `ControlesChat` es 1 a 1 por identidad (`Conectar()` desde una pestaña nueva reemplaza la
conexión vigente de esa identidad en el servidor), cuando la misma identidad tiene más de una
pestaña/ventana abierta, SHALL reconectarse (`ControlesChat.ConectarServidor()` + `Conectar()` +
`ReSend()` de nuevo) cada vez que una pestaña vuelve a estar en foco
(`document.visibilitychange` -> `visibilityState === "visible"`), para que la pestaña que el usuario
está mirando reciba las notificaciones en vivo.

#### Scenario: Refresh con pendientes ya existentes
- **WHEN** la plantilla carga con `_usuario.COD_USUARIO = 501` y `PROC_GET_CANT_NOTIF_MSJ_TICKET`
  devuelve `3`
- **THEN** el badge muestra "3", sin haber llegado ninguna notificación nueva en esa sesión

#### Scenario: Sin pendientes
- **WHEN** `PROC_GET_CANT_NOTIF_MSJ_TICKET` devuelve `0` para el usuario actual
- **THEN** el badge no se muestra

#### Scenario: Notificación nueva en vivo
- **WHEN** llega un mensaje por el canal `onNotifMsjTicketRecibido_U501` mientras la plantilla está
  cargada con `_usuario.COD_USUARIO = 501` y en foco
- **THEN** el badge se actualiza al nuevo conteo sin que el usuario recargue la página

#### Scenario: Notificación nueva en vivo para un cliente logueado
- **WHEN** llega un mensaje por el canal `onNotifMsjTicketRecibido_C501` mientras la plantilla está
  cargada con `_usuario.COD_CLIENTE = 501` y en foco
- **THEN** el badge se actualiza al nuevo conteo sin que el usuario recargue la página

#### Scenario: Pestaña que no originó el cambio recibe la notificación al volver a foco
- **WHEN** el mismo usuario tiene abiertas dos pestañas/ventanas distintas (por ejemplo
  `misTicketsInterno` y `pruebaAdjuntos?testNotificacion=1`), llega una notificación nueva mientras
  una de ellas está en segundo plano, y el usuario vuelve a esa pestaña (foco)
- **THEN** al recuperar el foco esa pestaña reconecta y el badge se actualiza al nuevo conteo, sin
  necesidad de recargar la página

#### Scenario: Pestaña en segundo plano no recibe la notificación hasta volver a foco
- **WHEN** llega una notificación nueva mientras una pestaña/ventana está en segundo plano (sin foco)
- **THEN** el badge de esa pestaña puede no reflejar el conteo actualizado hasta que el usuario vuelva
  a enfocarla (limitación conocida del hub 1 a 1 por identidad, no resuelta del todo por este fix)

### Requirement: Click en la campana abre un dropdown de solo lectura con el listado de notificaciones pendientes
Al hacer click en la campana, la plantilla SHALL abrir un dropdown/tooltip in-place (sin navegar a
otra página ni abrir pestaña/ventana nueva) con el listado de notificaciones pendientes del usuario
logueado, obtenido de `PROC_LIST_NOTIF_MSJ_TICKET` (incluye `DESCRIPCION_TIPO_NOTIF` resuelta contra
el catálogo `TIPO_NOTIF_TICKET`). El listado SHALL agrupar en una sola fila varios mensajes nuevos
del mismo ticket ("Tenés N mensajes nuevos en el ticket #<nro>" si N > 1, "Nuevo mensaje de <nombre>
en el ticket #<nro>" si es uno solo) y, con el mismo criterio de agrupamiento, varias notificaciones
de "cambio de estado/Accion (asignado)" (`TIPO_NOTIF = 7`) del mismo ticket, pero SHALL NOT combinar
en una misma fila notificaciones de tipos distintos del mismo ticket (mensaje nuevo, cambio de
estado, cambio de estado/Accion del asignado, presupuesto aprobado, presupuesto rechazado, ticket
asignado, evento de ticket agendado) — cada tipo se muestra en su propia fila con texto
distinguible (p. ej. "El ticket #<nro> cambió de estado a <ESTADO>" para cambio de estado al
cliente; para `TIPO_NOTIF = 7` ver el requirement de texto más abajo; para "Ticket asignado" y
"Evento de ticket agendado" se parsea `ESTADO_NUEVO` (formato fijo "<nombre> te asignó/te agendó el
ticket #<cod>" armado en el SP, ver `detalle_ticket_interno/notificacion-ticket-asignado-desarrollador`
y `agendaEventoTickets/notificacion-agendamiento-desarrollador`) para mostrar el nombre en negrita y
el ticket como link, igual criterio visual que el resto de los tipos -- si el texto no matchea ese
formato, se muestra `ESTADO_NUEVO` tal cual sin romper), y las de presupuesto
aprobado/rechazado SHALL mostrarse coloreadas en verde/rojo respectivamente. El dropdown SHALL ser de
solo lectura y navegación — no tiene ninguna acción de marcar como vista (ver el requerimiento de
auto-marcado de `notificacion-mensaje-nuevo` en `detalle_ticket`/`detalle_ticket_interno`, que cubre
limpiar las notificaciones sin necesidad de un botón manual).

Para `TIPO_NOTIF = 7`, cuando la fila es individual (una sola notificación, sin prefijo de grupo) el
texto depende de qué campos trae: solo `ESTADO_NUEVO` → "El ticket #<nro> cambió de estado a
<ESTADO_NUEVO>"; solo `ACCION_NUEVA` → "La próxima acción en el ticket #<nro> es <ACCION_NUEVA>";
ambos → "El ticket #<nro> cambió de estado a <ESTADO_NUEVO> y su próxima acción es <ACCION_NUEVA>".
Cuando el grupo tiene más de una notificación, SHALL anteponerse "Tenés N novedades en el ticket
#<nro>:" (igual criterio de pluralización que "mensaje nuevo") seguido del texto de la más reciente
SIN repetir la mención al ticket dentro de ese texto (ya mencionado una vez en el prefijo): solo
`ESTADO_NUEVO` → "El ticket cambió de estado a <ESTADO_NUEVO>"; solo `ACCION_NUEVA` → "La próxima
acción es <ACCION_NUEVA>"; ambos → "El ticket cambió de estado a <ESTADO_NUEVO> y su próxima acción
es <ACCION_NUEVA>" -- mismo criterio que la grilla `abm/notificaciones`.

#### Scenario: Click en la campana abre el dropdown
- **WHEN** el usuario hace click en el ícono de campana
- **THEN** se abre un dropdown in-place con el listado de `PROC_LIST_NOTIF_MSJ_TICKET` para el
  usuario actual, sin navegación ni pestaña nueva

#### Scenario: Varios mensajes nuevos del mismo ticket se agrupan
- **WHEN** el listado trae 3 notificaciones de tipo "mensaje nuevo" para el mismo ticket #456
- **THEN** el dropdown muestra una sola fila: "Tenés 3 mensajes nuevos en el ticket #456"

#### Scenario: Mensaje nuevo y cambio de estado del mismo ticket no se combinan
- **WHEN** el listado trae una notificación de "mensaje nuevo" y una de "cambio de estado" para el
  mismo ticket #789
- **THEN** el dropdown muestra dos filas separadas, una por cada tipo, nunca combinadas en una

#### Scenario: Presupuesto aprobado y rechazado se distinguen por color
- **WHEN** el listado trae una notificación de "presupuesto aprobado" (`TIPO_NOTIF = 3`) y una de
  "presupuesto rechazado" (`TIPO_NOTIF = 4`)
- **THEN** el dropdown muestra la primera coloreada en verde y la segunda en rojo

#### Scenario: Notificación de "Ticket asignado" muestra el texto personalizado
- **WHEN** el listado trae una notificación de tipo "Ticket asignado" con
  `ESTADO_NUEVO = "Bautista Rodriguez te asignó el ticket #1234"`
- **THEN** el dropdown muestra "Bautista Rodriguez te asignó el ticket #1234" (con "Bautista
  Rodriguez" en negrita y el ticket como link), sin anteponerle la descripción genérica del catálogo

#### Scenario: Una sola notificación de cambio de estado/Accion del asignado
- **WHEN** el listado trae una única notificación `TIPO_NOTIF = 7` del ticket #456 con
  `ESTADO_NUEVO = "En proceso"` y `ACCION_NUEVA` nula
- **THEN** el dropdown muestra una fila: "El ticket #456 cambió de estado a En proceso"

#### Scenario: Varias notificaciones de cambio de estado/Accion del asignado del mismo ticket se agrupan
- **WHEN** el listado trae 2 notificaciones `TIPO_NOTIF = 7` del mismo ticket #456 (una de cambio de
  estado y, más reciente, una unificada con `ESTADO_NUEVO` y `ACCION_NUEVA`)
- **THEN** el dropdown muestra una sola fila: "Tenés 2 novedades en el ticket #456: El ticket
  cambió de estado a <ESTADO_NUEVO> y su próxima acción es <ACCION_NUEVA>" -- sin repetir la mención
  al ticket dentro del texto embebido (ya mencionado una vez en el prefijo "Tenés N novedades en el
  ticket #456:"), mismo criterio que la grilla `abm/notificaciones`

#### Scenario: Notificación de solo cambio de Accion del asignado
- **WHEN** el listado trae una notificación `TIPO_NOTIF = 7` del ticket #789 con `ESTADO_NUEVO` nulo
  y `ACCION_NUEVA = "Para facturar"`
- **THEN** el dropdown muestra "La próxima acción en el ticket #789 es Para facturar"

### Requirement: Click en una notificación navega al ticket correspondiente
Cada fila del dropdown SHALL linkear al ticket correspondiente: `abm/detalleTicketInterno` si
`_usuario.DE_CREAR` indica un usuario administrador, `abm/detalleTicket` si es un cliente.

#### Scenario: Click de un admin navega a detalleTicketInterno
- **WHEN** un usuario con `_usuario.DE_CREAR` de administrador hace click en una fila del dropdown
  correspondiente al ticket #123
- **THEN** el navegador va a `abm/detalleTicketInterno` para el ticket #123

#### Scenario: Click de un cliente navega a detalleTicket
- **WHEN** un usuario cliente (`_usuario.DE_CREAR` no administrador) hace click en una fila del
  dropdown correspondiente al ticket #123
- **THEN** el navegador va a `abm/detalleTicket` para el ticket #123

### Requirement: Botón "Ver todas las notificaciones" navega a abm/notificaciones
El dropdown SHALL mostrar un link "Ver todas las notificaciones" al pie del listado, con la ruta
fija a `abm/notificaciones` (sin lógica en JS, ya que el destino nunca varía en runtime).

#### Scenario: Click en "Ver todas las notificaciones" navega al formulario
- **WHEN** el usuario hace click en "Ver todas las notificaciones" del dropdown
- **THEN** el navegador va a `abm/notificaciones`
