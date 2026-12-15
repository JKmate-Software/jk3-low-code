# acceso-perfil-sidebar-topbar Specification

## Purpose

Da a cualquier usuario logueado del Portal de Tickets, sin importar su perfil (cliente, admin o
interno tercerizado/externo `PROPIO=0`), un acceso visible a su propia sección "Perfil"
(`/abm/perfil_usuario_tickets`) tanto desde el sidebar como desde el avatar del topbar.

## Requirements

### Requirement: Ítem "Perfil" en el sidebar completo
`crearListadoTiposReclamosMenu()` (plantilla.js del Portal de Tickets) SHALL renderizar, para
cualquier usuario con sidebar completo (`_usuario.PROPIO !== 0`, sea admin o cliente), un ítem con
texto "Perfil" y `href="/abm/perfil_usuario_tickets"`, navegando en la misma pestaña, ubicado en la
penúltima posición del menú -- inmediatamente antes del ítem "Notificaciones", que SHALL quedar como
el último ítem del menú.

#### Scenario: Usuario admin ve "Perfil" penúltimo y "Notificaciones" último
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta para un usuario admin con sidebar completo
  (`_usuario.DE_CREAR === 1`, `_usuario.PROPIO === 1`)
- **THEN** el HTML de `#sidebar-nav` contiene un ítem "Perfil" con `href="/abm/perfil_usuario_tickets"`
  ubicado inmediatamente antes del ítem "Notificaciones", y "Notificaciones" es el último ítem del
  menú (incluida la sección "Administración" si corresponde, que pasa a ubicarse antes de "Perfil")

#### Scenario: Usuario cliente ve "Perfil" penúltimo y "Notificaciones" último
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta para un usuario cliente
  (`_usuario.DE_CREAR !== 1`)
- **THEN** el HTML de `#sidebar-nav` contiene el ítem "Perfil" con
  `href="/abm/perfil_usuario_tickets"` inmediatamente antes de "Notificaciones", que es el último
  ítem del menú

### Requirement: Ítem "Perfil" en el sidebar reducido de usuarios PROPIO=0
Cuando `esAdmin` es `true` y `_usuario.PROPIO === 0`, `crearListadoTiposReclamosMenu()` SHALL sumar
un quinto ítem "Perfil" (`href="/abm/perfil_usuario_tickets"`) a los 4 ítems fijos ya definidos por
`portal_de_tickets/restriccion-navegacion-propio`, ubicado en la penúltima posición -- inmediatamente
antes de "Notificaciones", que SHALL quedar como el último ítem de ese sidebar reducido.

#### Scenario: Usuario interno con PROPIO=0 ve "Perfil" en su sidebar reducido
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR === 1` y
  `_usuario.PROPIO === 0`
- **THEN** el HTML de `#sidebar-nav` contiene exactamente los ítems "Mi agenda", "Mis Tareas",
  "Guías y ayuda", "Perfil" y "Notificaciones", en ese orden, con "Perfil" penúltimo y
  "Notificaciones" último

### Requirement: Link de navegación en el avatar del topbar
El bloque `.contenedor-perfil` del topbar (`plantilla.html`) SHALL ser un link
(`<a href="/abm/perfil_usuario_tickets">`) que navegue en la misma pestaña a la sección "Perfil",
visible y funcional para cualquier usuario logueado del Portal de Tickets, incluidos los usuarios con
`_usuario.PROPIO === 0`.

#### Scenario: Click en el avatar del topbar navega a Perfil
- **WHEN** cualquier usuario logueado hace click en el bloque `.contenedor-perfil` del topbar
- **THEN** el navegador va a `/abm/perfil_usuario_tickets` en la misma pestaña

#### Scenario: Usuario PROPIO=0 también puede acceder desde el avatar
- **WHEN** un usuario con `_usuario.DE_CREAR === 1` y `_usuario.PROPIO === 0` hace click en el
  avatar del topbar
- **THEN** llega a `/abm/perfil_usuario_tickets` sin ser redirigido por el guard de navegación de
  `portal_de_tickets/restriccion-navegacion-propio`
