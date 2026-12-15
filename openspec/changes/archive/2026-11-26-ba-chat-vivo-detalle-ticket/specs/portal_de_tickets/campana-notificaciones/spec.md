## MODIFIED Requirements

### Requirement: Badge con el conteo real de pendientes, persistente entre refrescos
Al cargar la plantilla (si la campana es visible), SHALL consultarse
`PROC_GET_CANT_NOTIF_MSJ_TICKET` con `P_COD_USUARIO = _usuario.COD_USUARIO` y, si la sesión es de
cliente (`COD_CLIENTE_LOGIN` informado), también `P_COD_CLIENTE = COD_CLIENTE_LOGIN`. Si el conteo
devuelto es mayor a 0, SHALL mostrarse un badge con ese número exacto sobre la campana; si es 0, el
badge SHALL NOT mostrarse. El mismo conteo SHALL actualizarse en vivo al recibir una notificación
nueva por `ControlesChat.ReSend` en el canal `onNotifMsjTicketRecibido_U<COD_USUARIO>`/
`onNotifMsjTicketRecibido_C<COD_CLIENTE>` (consultando de nuevo el webservice de conteo), sin esperar
a un refresh de página. Dado que el hub de SignalR usado por `ControlesChat` es 1 a 1 por identidad
(`Conectar()` desde una pestaña nueva reemplaza la conexión vigente de esa identidad en el servidor),
cuando la misma identidad tiene más de una pestaña/ventana abierta, SHALL reconectarse
(`ControlesChat.ConectarServidor()` + `Conectar()` + `ReSend()` de nuevo) cada vez que una pestaña
vuelve a estar en foco (`document.visibilitychange` -> `visibilityState === "visible"`), para que la
pestaña que el usuario está mirando reciba las notificaciones en vivo.

#### Scenario: Refresh con pendientes ya existentes
- **WHEN** la plantilla carga y `PROC_GET_CANT_NOTIF_MSJ_TICKET` devuelve `3`
- **THEN** el badge muestra "3", sin haber llegado ninguna notificación nueva en esa sesión

#### Scenario: Sin pendientes
- **WHEN** `PROC_GET_CANT_NOTIF_MSJ_TICKET` devuelve `0`
- **THEN** el badge no se muestra

#### Scenario: Notificación nueva en vivo
- **WHEN** llega un mensaje por el canal `onNotifMsjTicketRecibido_U<COD_USUARIO>` mientras la
  plantilla está cargada y en foco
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
