## REMOVED Requirements

### Requirement: Vista de notificaciones reales activada por `?testNotificacion`
Cuando la URL de `abm/pruebaAdjuntos` incluye el parámetro `testNotificacion`, `FORM_onLoad.js` SHALL
mostrar el listado de notificaciones reales del usuario actual (`PROC_LIST_NOTIF_MSJ_TICKET`) en vez
del chat de prueba, sin alterar el comportamiento existente del parámetro `notificaciones` (prototipo
`CHAT_PRUEBA`).

#### Scenario: Parámetro presente
- **WHEN** se carga `abm/pruebaAdjuntos?testNotificacion`
- **THEN** se oculta el chat y se muestra el listado de `PROC_LIST_NOTIF_MSJ_TICKET` para el usuario
  actual

#### Scenario: Prototipo existente sin cambios
- **WHEN** se carga `abm/pruebaAdjuntos?notificaciones=1`
- **THEN** se sigue mostrando el listado de `PROC_GET_NOTI_CHAT_PRUEBA` como hoy, sin relación con
  `PROC_LIST_NOTIF_MSJ_TICKET`

### Requirement: Solo las notificaciones del usuario actual
El listado SHALL traer únicamente las notificaciones dirigidas al usuario actual (`_usuario.COD_USUARIO`
y, si corresponde, `COD_CLIENTE_LOGIN`), nunca las de otro usuario o cliente.

#### Scenario: Filtrado por destinatario actual
- **WHEN** existen notificaciones pendientes para `COD_USUARIO_DESTINO = 34` y para
  `COD_USUARIO_DESTINO = 501`, y la sesión actual es `_usuario.COD_USUARIO = 34`
- **THEN** el listado muestra solo las notificaciones con `COD_USUARIO_DESTINO = 34`

### Requirement: Marcar como vista(s) actualiza el conteo de la plantilla
Cada notificación listada SHALL tener una acción para marcarla como vista
(`PROC_MARCAR_VISTA_NOTIF_TICKET`) y SHALL existir una acción para marcar todas
(`PROC_MARCAR_TODAS_NOTIF_TICKET`). Tras cualquiera de las dos, una consulta posterior a
`PROC_GET_CANT_NOTIF_MSJ_TICKET` SHALL reflejar el nuevo conteo, llegando a 0 si no quedan
pendientes.

#### Scenario: Marcar una notificación como vista
- **WHEN** el usuario marca como vista una notificación pendiente
- **THEN** `PROC_GET_CANT_NOTIF_MSJ_TICKET` para ese usuario devuelve un pendiente menos

#### Scenario: Marcar todas como vistas deja el conteo en 0
- **WHEN** el usuario marca todas sus notificaciones pendientes como vistas
- **THEN** `PROC_GET_CANT_NOTIF_MSJ_TICKET` devuelve 0 para ese usuario

**Reason**: la vista de notificaciones reales por `?testNotificacion` se elimina al vaciar
`abm/pruebaAdjuntos` para reutilizarlo como sandbox del prototipo de foto de perfil (tarea JKmate
#7155).
**Migration**: no aplica — era un prototipo descartable sin uso productivo; los stored procedures
`PROC_LIST_NOTIF_MSJ_TICKET`, `PROC_MARCAR_VISTA_NOTIF_TICKET`, `PROC_MARCAR_TODAS_NOTIF_TICKET` y
`PROC_GET_CANT_NOTIF_MSJ_TICKET` no se modifican ni se eliminan, solo deja de haber una vista
puntual de ellos en este sandbox.
