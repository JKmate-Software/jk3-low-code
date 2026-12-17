# perfil_usuario_tickets/preferencia-notificaciones-escritorio Specification

## Purpose

Permitir que cada usuario habilite o deshabilite, desde su propio perfil, el disparo de
notificaciones de escritorio nativas del navegador para las novedades de "Portal de Tickets".

## Requirements

### Requirement: Checkbox de preferencia debajo del panel "Datos del usuario"
El formulario `abm/perfil_usuario_tickets` SHALL mostrar un control checkbox "Habilitar
notificaciones de escritorio" debajo del panel "Datos del usuario" (ver
`perfil_usuario_tickets/panel-datos-usuario-real`), que al cargar el formulario refleje el estado
persistido de la preferencia del usuario logueado (tildado si está habilitada, destildado en caso
contrario o si no hay preferencia guardada).

#### Scenario: Carga del formulario con preferencia habilitada
- **WHEN** un usuario con la preferencia ya guardada como habilitada abre `abm/perfil_usuario_tickets`
- **THEN** el checkbox "Habilitar notificaciones de escritorio" aparece tildado debajo del panel
  "Datos del usuario"

#### Scenario: Carga del formulario sin preferencia guardada
- **WHEN** un usuario sin preferencia guardada abre `abm/perfil_usuario_tickets`
- **THEN** el checkbox aparece destildado

### Requirement: Tildar el checkbox pide permiso del navegador y persiste solo si se concede
Al tildar el checkbox, el sistema SHALL invocar `Notification.requestPermission()` únicamente si
`Notification.permission === "default"`. Si el permiso resultante (o el ya existente) es
`"granted"`, el sistema SHALL disparar una `Notification` de prueba con icono
`/images/isotipoJakemate.png` confirmando que las notificaciones de escritorio quedaron habilitadas,
y persistir la preferencia del usuario como habilitada. Si el permiso es `"denied"` (ya denegado
antes, o denegado en este mismo pedido), el checkbox SHALL NOT quedar persistido como habilitado —
vuelve a destildarse en pantalla.

#### Scenario: Usuario tilda el checkbox y concede el permiso por primera vez
- **WHEN** `Notification.permission` es `"default"` y el usuario tilda el checkbox y acepta el
  prompt del navegador
- **THEN** se dispara una `Notification` de prueba con icono `/images/isotipoJakemate.png` y la
  preferencia queda persistida como habilitada

#### Scenario: Usuario tilda el checkbox pero rechaza el permiso
- **WHEN** `Notification.permission` es `"default"` y el usuario tilda el checkbox pero rechaza el
  prompt del navegador
- **THEN** no se dispara ninguna `Notification`, el checkbox vuelve a quedar destildado y la
  preferencia NO se persiste como habilitada

#### Scenario: Usuario tilda el checkbox con el permiso ya concedido de antes
- **WHEN** `Notification.permission` ya es `"granted"` (concedido en una sesión anterior) y el
  usuario tilda el checkbox
- **THEN** se dispara la `Notification` de prueba sin pedir permiso de nuevo, y la preferencia queda
  persistida como habilitada

#### Scenario: Usuario tilda el checkbox con el permiso ya denegado de antes
- **WHEN** `Notification.permission` ya es `"denied"` y el usuario tilda el checkbox
- **THEN** el checkbox vuelve a quedar destildado y la preferencia NO se persiste como habilitada
  (no hay forma de volver a pedir el permiso del navegador una vez denegado, salvo que el usuario lo
  habilite manualmente en la configuración del sitio)

### Requirement: Destildar el checkbox persiste la preferencia como deshabilitada
Al destildar el checkbox, el sistema SHALL persistir la preferencia del usuario como deshabilitada,
sin pedir ni modificar el permiso del navegador.

#### Scenario: Usuario destilda el checkbox
- **WHEN** un usuario con la preferencia habilitada destilda el checkbox
- **THEN** la preferencia queda persistida como deshabilitada
