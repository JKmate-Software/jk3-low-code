# portal_de_tickets/notificacion-escritorio Specification

## Purpose

Disparar, en forma genérica para cualquier tipo de notificación, una `Notification` de escritorio
nativa equivalente al toast `BSNotify` que ya dispara "Portal de Tickets", para que el usuario se
entere de novedades aunque no esté mirando esa pestaña.

## Requirements

### Requirement: Disparo genérico de Notification nativa junto al toast
El `forEach` de notificaciones nuevas en `revisarNotificacionesParaToast` (`plantilla.js`) SHALL
disparar, en paralelo a `dispararToastNotif(n)`, una `Notification` nativa con el texto de
`textoToastNotif(n)`, para cualquier `TIPO_NOTIF` existente o que se agregue a futuro, sin lógica
particular por tipo, cuando se cumplen a la vez:
(a) la preferencia del usuario (`perfil_usuario_tickets/preferencia-notificaciones-escritorio`) está
habilitada,
(b) `Notification.permission === "granted"`, y
(c) `document.visibilityState === "hidden" || !document.hasFocus()`.

#### Scenario: Notificación de un tipo existente con todas las condiciones cumplidas
- **WHEN** llega una notificación de "cambio de estado" para el ticket #456, la preferencia del
  usuario está habilitada, el permiso está concedido, y el usuario está en otra pestaña
  (`document.visibilityState === "hidden"`)
- **THEN** se dispara una `Notification` nativa con el mismo texto que usaría el toast de esa
  notificación, además del toast en sí si correspondiera

#### Scenario: Tipo de notificación nuevo sin armado propio
- **WHEN** llega una notificación de un `TIPO_NOTIF` agregado a futuro que no tiene lógica propia en
  `dispararToastNotif`/`textoToastNotif` (cae en `DESCRIPCION_TIPO_NOTIF` del catálogo), con las
  demás condiciones cumplidas
- **THEN** se dispara igual la `Notification` nativa con el texto genérico que devuelve
  `textoToastNotif(n)` para ese tipo, sin requerir cambios en este mecanismo

#### Scenario: Preferencia deshabilitada
- **WHEN** llega una notificación con las condiciones (b) y (c) cumplidas pero la preferencia del
  usuario está deshabilitada
- **THEN** no se dispara ninguna `Notification` nativa (el toast sigue funcionando igual que hoy)

#### Scenario: Permiso del navegador no concedido
- **WHEN** llega una notificación con la preferencia habilitada y (c) cumplida, pero
  `Notification.permission` no es `"granted"`
- **THEN** no se dispara ninguna `Notification` nativa

### Requirement: Independiente de la supresión de toast por ticket abierto en vivo
La supresión de toast de `revisarNotificacionesParaToast` (línea 472-474: `TIPO_NOTIF === 1` +
`window.ticketAbiertoEnVivoCodReclamo === Number(n.COD_RECLAMO)`) SHALL seguir siendo exclusiva del
toast. El disparo de la `Notification` nativa SHALL evaluarse de forma independiente, usando
únicamente los tres criterios del requirement anterior — se dispara aunque el toast se haya
suprimido por esa razón, siempre que el usuario esté fuera de foco/pestaña.

#### Scenario: Toast suprimido por ticket abierto, pero usuario fuera de foco
- **WHEN** el usuario tiene abierto en vivo el ticket #456 (`window.ticketAbiertoEnVivoCodReclamo
  === 456`), llega una notificación de "mensaje nuevo" para ese mismo ticket, la preferencia está
  habilitada, el permiso está concedido, y el usuario está fuera de foco de la ventana
  (`!document.hasFocus()`)
- **THEN** el toast se suprime (igual que hoy) pero la `Notification` nativa se dispara igual

#### Scenario: Toast suprimido por ticket abierto y usuario en foco
- **WHEN** las mismas condiciones del escenario anterior, pero el usuario está con la pestaña en
  foco (`document.hasFocus()` true y `visibilityState === "visible"`)
- **THEN** ni el toast ni la `Notification` nativa se disparan

### Requirement: Sin disparo con la pestaña en foco
Mientras el usuario tenga la pestaña de "Portal de Tickets" visible y con foco de ventana
(`document.visibilityState === "visible"` y `document.hasFocus()` true), el sistema SHALL NOT
disparar ninguna `Notification` nativa, sin importar el estado de la preferencia o del permiso, esté
o no el usuario dentro de un ticket puntual.

#### Scenario: Usuario con la pestaña en foco recibe una notificación
- **WHEN** llega cualquier notificación con la preferencia habilitada y el permiso concedido,
  mientras el usuario tiene la pestaña de "Portal de Tickets" visible y en foco
- **THEN** no se dispara ninguna `Notification` nativa (el toast, si corresponde, se muestra con
  normalidad)
