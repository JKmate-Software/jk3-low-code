## ADDED Requirements

### Requirement: Listado se actualiza en vivo también desde otra pestaña/ventana de la sesión
El listado de `?testNotificacion=1` SHALL refrescarse en vivo (sin recargar la página) cuando llega
una notificación nueva o cuando una notificación se marca como vista, incluso si ese evento se
originó en otra pestaña/ventana de la misma sesión del usuario de prueba (`COD_USUARIO = 34`).

#### Scenario: Notificación nueva originada en otra pestaña
- **WHEN** con `abm/pruebaAdjuntos?testNotificacion=1` abierto en una ventana y `misTicketsInterno`
  abierto en otra, llega una notificación nueva mientras el usuario está parado en `misTicketsInterno`
- **THEN** el listado de la ventana de `pruebaAdjuntos?testNotificacion=1` se actualiza solo, sin que
  el usuario cambie de pestaña ni recargue

#### Scenario: Marcado como vista originado en otra pestaña
- **WHEN** el usuario marca una o todas las notificaciones como vistas desde una pestaña, teniendo
  otra pestaña con `pruebaAdjuntos?testNotificacion=1` abierta
- **THEN** el listado de esa otra pestaña refleja el nuevo estado (notificación marcada, o listado
  vacío si eran todas) sin recargar
