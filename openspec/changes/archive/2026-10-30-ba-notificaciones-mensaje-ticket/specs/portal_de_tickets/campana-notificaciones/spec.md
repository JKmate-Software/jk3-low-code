## Purpose

Define el ícono de campana de notificaciones en el top bar de la plantilla "Portal de Tickets":
visibilidad, conteo de pendientes y navegación, acotado a la prueba de `COD_USUARIO=34`.

## ADDED Requirements

### Requirement: Campana visible únicamente para el usuario de prueba
La plantilla SHALL mostrar el ícono de campana en el top bar únicamente cuando
`_usuario.COD_USUARIO === 34`. Para cualquier otro `COD_USUARIO`, el ícono SHALL NOT renderizarse.

#### Scenario: Usuario de prueba
- **WHEN** la plantilla carga con `_usuario.COD_USUARIO = 34`
- **THEN** el ícono de campana aparece en el top bar

#### Scenario: Usuario distinto
- **WHEN** la plantilla carga con `_usuario.COD_USUARIO = 501`
- **THEN** el ícono de campana no aparece en el top bar

### Requirement: Badge con el conteo real de pendientes, persistente entre refrescos
Al cargar la plantilla (si la campana es visible), SHALL consultarse
`PROC_GET_CANT_NOTIF_MSJ_TICKET` con `P_COD_USUARIO = _usuario.COD_USUARIO` y, si la sesión es de
cliente (`COD_CLIENTE_LOGIN` informado), también `P_COD_CLIENTE = COD_CLIENTE_LOGIN`. Si el conteo
devuelto es mayor a 0, SHALL mostrarse un badge con ese número exacto sobre la campana; si es 0, el
badge SHALL NOT mostrarse. El mismo conteo SHALL actualizarse en vivo al recibir una notificación
nueva por `ControlesChat.ReSend` en el canal `onNotifMsjTicketRecibido_U34` (consultando de nuevo el
webservice de conteo), sin esperar a un refresh de página.

#### Scenario: Refresh con pendientes ya existentes
- **WHEN** la plantilla carga y `PROC_GET_CANT_NOTIF_MSJ_TICKET` devuelve `3`
- **THEN** el badge muestra "3", sin haber llegado ninguna notificación nueva en esa sesión

#### Scenario: Sin pendientes
- **WHEN** `PROC_GET_CANT_NOTIF_MSJ_TICKET` devuelve `0`
- **THEN** el badge no se muestra

#### Scenario: Notificación nueva en vivo
- **WHEN** llega un mensaje por el canal `onNotifMsjTicketRecibido_U34` mientras la plantilla está
  cargada
- **THEN** el badge se actualiza al nuevo conteo sin que el usuario recargue la página

### Requirement: Click en la campana navega al modo de notificaciones de pruebaAdjuntos
Al hacer click en la campana, la plantilla SHALL navegar a `abm/pruebaAdjuntos?testNotificacion`.

#### Scenario: Click en la campana
- **WHEN** el usuario hace click en el ícono de campana
- **THEN** el navegador va a `abm/pruebaAdjuntos?testNotificacion`
