## MODIFIED Requirements

### Requirement: Avatar del actor identificado en el toast (mensaje nuevo / ticket asignado / evento agendado)
Cuando la notificación recibida es de `TIPO_NOTIF` "mensaje nuevo", "ticket asignado" o "evento de
ticket agendado" (tipos con una persona real identificada — remitente del mensaje, o quien
asignó/agendó, ya extraído por `notifParsearAsignacionAgendamientoCampana()`), el toast `BSNotify`
SHALL incluir el avatar de esa persona (iniciales + color de fondo), calculado con el mismo criterio
que ya usan `avatarConNombre()`/`getIniciales()` (`misTareas`) y
`notifAvatarRemitente()`/`notifIniciales()` (`notificaciones`): iniciales de hasta 2 palabras del
nombre, sobre un fondo del color `COLOR_PERFIL_JK` de esa persona, o `#3B82F6` si no tiene color de
perfil asignado.
Para `TIPO_NOTIF` "cambio de estado", "cambio de estado/Accion (asignado)" y "presupuesto
aprobado"/"rechazado" (tipos sin ninguna persona real asociada en el payload actual), el toast SHALL
NOT mostrar avatar ni nombre de usuario alguno — el texto queda genérico (ver requirement de toast
simultáneo), sin inventar una persona ni un avatar genérico de reemplazo.

#### Scenario: Mensaje nuevo de un remitente con color de perfil asignado
- **WHEN** llega una notificación de "mensaje nuevo" cuyo remitente es "Bautista Rodriguez" con
  `COLOR_PERFIL_JK = "#FF5722"`
- **THEN** el `BSNotify` muestra el avatar con iniciales "BR" sobre fondo `#FF5722`, junto al texto
  "Nuevo mensaje de Bautista Rodriguez en el ticket #<nro>"

#### Scenario: Mensaje nuevo de un remitente sin color de perfil asignado
- **WHEN** llega una notificación de "mensaje nuevo" cuyo remitente no tiene `COLOR_PERFIL_JK`
- **THEN** el `BSNotify` muestra el avatar con fondo `#3B82F6`

#### Scenario: Ticket asignado o evento agendado con nombre parseable
- **WHEN** llega una notificación de "ticket asignado" cuyo `ESTADO_NUEVO` es "Mariana Gómez te asignó
  el ticket #789"
- **THEN** el `BSNotify` muestra el avatar con iniciales "MG" (color `COLOR_PERFIL_JK` de Mariana
  Gómez si está disponible, o `#3B82F6` por defecto), junto al texto ya armado por
  `notifParsearAsignacionAgendamientoCampana()`

#### Scenario: Cambio de estado o presupuesto aprobado/rechazado no muestran avatar
- **WHEN** llega una notificación de "cambio de estado" (o "presupuesto aprobado"/"rechazado") para
  el ticket #456
- **THEN** el `BSNotify` muestra el texto genérico correspondiente sin ningún avatar ni nombre de
  usuario

#### Scenario: Cambio de estado/Accion del asignado no muestra avatar
- **WHEN** llega una notificación propia `TIPO_NOTIF = 7` ("cambio de estado/Accion del asignado")
  para el ticket #456
- **THEN** el `BSNotify` muestra el texto genérico correspondiente (según la variante de
  `ESTADO_NUEVO`/`ACCION_NUEVA` presente) sin ningún avatar ni nombre de usuario
