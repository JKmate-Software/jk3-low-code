## MODIFIED Requirements

### Requirement: Click en la campana abre un dropdown de solo lectura con el listado de notificaciones pendientes
Al hacer click en la campana, la plantilla SHALL abrir un dropdown/tooltip in-place (sin navegar a
otra página ni abrir pestaña/ventana nueva) con el listado de notificaciones pendientes del usuario
logueado, obtenido de `PROC_LIST_NOTIF_MSJ_TICKET` (incluye `DESCRIPCION_TIPO_NOTIF` resuelta contra
el catálogo `TIPO_NOTIF_TICKET`). El listado SHALL agrupar varios mensajes nuevos del mismo ticket en
una sola fila ("Tenés N mensajes nuevos en el ticket #<nro>" si N > 1, "Nuevo mensaje de <nombre> en
el ticket #<nro>" si es uno solo), pero SHALL NOT combinar en una misma fila notificaciones de tipos
distintos del mismo ticket (mensaje nuevo, cambio de estado, presupuesto aprobado, presupuesto
rechazado, ticket asignado, evento de ticket agendado) — cada tipo se muestra en su propia fila con
texto distinguible (p. ej. "El ticket #<nro> cambió de estado a <ESTADO>" para cambio de estado; para
"Ticket asignado" y "Evento de ticket agendado" se parsea `ESTADO_NUEVO` (formato fijo "<nombre> te
asignó/te agendó el ticket #<cod>" armado en el SP, ver
`detalle_ticket_interno/notificacion-ticket-asignado-desarrollador` y
`agendaEventoTickets/notificacion-agendamiento-desarrollador`) para mostrar el nombre en negrita y el
ticket como link, igual criterio visual que el resto de los tipos -- si el texto no matchea ese
formato, se muestra `ESTADO_NUEVO` tal cual sin romper), y las de presupuesto
aprobado/rechazado SHALL mostrarse coloreadas en verde/rojo respectivamente. El dropdown SHALL ser de
solo lectura y navegación — no tiene ninguna acción de marcar como vista (ver el requerimiento de
auto-marcado de `notificacion-mensaje-nuevo` en `detalle_ticket`/`detalle_ticket_interno`, que cubre
limpiar las notificaciones sin necesidad de un botón manual).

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
