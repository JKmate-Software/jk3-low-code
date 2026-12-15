## RENAMED Requirements

- FROM: `### Requirement: Campana visible únicamente para el usuario de prueba`
- TO: `### Requirement: Campana visible para cualquier usuario logueado`
- FROM: `### Requirement: Badge con el conteo real de pendientes, persistente entre refrescos`
- TO: `### Requirement: Badge con el conteo real de pendientes del usuario actual, persistente entre refrescos`

## MODIFIED Requirements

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
nuevo el webservice de conteo, sin esperar a un refresh de página.

#### Scenario: Refresh con pendientes ya existentes
- **WHEN** la plantilla carga con `_usuario.COD_USUARIO = 501` y `PROC_GET_CANT_NOTIF_MSJ_TICKET`
  devuelve `3`
- **THEN** el badge muestra "3", sin haber llegado ninguna notificación nueva en esa sesión

#### Scenario: Sin pendientes
- **WHEN** `PROC_GET_CANT_NOTIF_MSJ_TICKET` devuelve `0` para el usuario actual
- **THEN** el badge no se muestra

#### Scenario: Notificación nueva en vivo
- **WHEN** llega un mensaje por el canal `onNotifMsjTicketRecibido_U501` mientras la plantilla está
  cargada con `_usuario.COD_USUARIO = 501`
- **THEN** el badge se actualiza al nuevo conteo sin que el usuario recargue la página

#### Scenario: Notificación nueva en vivo para un cliente logueado
- **WHEN** llega un mensaje por el canal `onNotifMsjTicketRecibido_C501` mientras la plantilla está
  cargada con `_usuario.COD_CLIENTE = 501`
- **THEN** el badge se actualiza al nuevo conteo sin que el usuario recargue la página

### Requirement: Click en la campana navega al modo de notificaciones de pruebaAdjuntos
Al hacer click en la campana, la plantilla SHALL navegar a `abm/pruebaAdjuntos?testNotificacion=1`.

#### Scenario: Click en la campana
- **WHEN** el usuario hace click en el ícono de campana
- **THEN** el navegador va a `abm/pruebaAdjuntos?testNotificacion=1`
