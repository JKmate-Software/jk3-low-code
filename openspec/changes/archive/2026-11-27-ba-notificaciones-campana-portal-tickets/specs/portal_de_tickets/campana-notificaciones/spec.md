## ADDED Requirements

### Requirement: Click en la campana abre un dropdown de solo lectura con el listado de notificaciones pendientes
Al hacer click en la campana, la plantilla SHALL abrir un dropdown/tooltip in-place (sin navegar a
otra página ni abrir pestaña/ventana nueva) con el listado de notificaciones pendientes del usuario
logueado, obtenido de `PROC_LIST_NOTIF_MSJ_TICKET` (incluye `DESCRIPCION_TIPO_NOTIF` resuelta contra
el catálogo `TIPO_NOTIF_TICKET`). El listado SHALL agrupar varios mensajes nuevos del mismo ticket en
una sola fila ("Tenés N mensajes nuevos en el ticket #<nro>" si N > 1, "Nuevo mensaje de <nombre> en
el ticket #<nro>" si es uno solo), pero SHALL NOT combinar en una misma fila notificaciones de tipos
distintos del mismo ticket (mensaje nuevo, cambio de estado, presupuesto aprobado, presupuesto
rechazado) — cada tipo se muestra en su propia fila con texto distinguible (p. ej. "El ticket #<nro>
cambió de estado a <ESTADO>" para cambio de estado), y las de presupuesto aprobado/rechazado SHALL
mostrarse coloreadas en verde/rojo respectivamente. El dropdown SHALL ser de solo lectura y
navegación — no tiene ninguna acción de marcar como vista (ver el requerimiento de auto-marcado de
`notificacion-mensaje-nuevo` en `detalle_ticket`/`detalle_ticket_interno`, que cubre limpiar las
notificaciones sin necesidad de un botón manual).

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

### Requirement: Botón "Ver todas las notificaciones" como placeholder sin funcionalidad
El dropdown SHALL mostrar un botón "Ver todas las notificaciones" al pie del listado. El botón SHALL
NOT tener ningún handler funcional en este change (el formulario que debería abrir no existe
todavía) — queda visualmente presente pero sin acción al hacer click, para un change futuro que lo
conecte a su formulario de destino.

#### Scenario: Click en "Ver todas las notificaciones" no hace nada
- **WHEN** el usuario hace click en el botón "Ver todas las notificaciones" del dropdown
- **THEN** no ocurre ninguna navegación ni acción visible (placeholder sin funcionalidad)

## REMOVED Requirements

### Requirement: Click en la campana navega al modo de notificaciones de pruebaAdjuntos
**Reason**: Reemplazado por el dropdown in-place del requerimiento "Click en la campana abre un
dropdown de solo lectura con el listado de notificaciones pendientes" — `pruebaAdjuntos?testNotificacion=1`
deja de ser la vía de acceso a notificaciones reales.
**Migration**: Ningún cambio de datos necesario; los consumidores del link anterior deben usar el
dropdown de la campana. El prototipo `pruebaAdjuntos?testNotificacion=1` sigue existiendo pero ya no
es la UI de referencia (ver capability `prueba_adjuntos/vista-notificaciones-reales`).
