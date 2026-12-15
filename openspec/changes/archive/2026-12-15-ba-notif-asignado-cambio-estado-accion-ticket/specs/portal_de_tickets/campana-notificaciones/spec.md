## MODIFIED Requirements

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
