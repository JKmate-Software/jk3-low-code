# sidebar-notificaciones-todos-usuarios Specification

## Purpose

Define el ítem "Notificaciones" del sidebar del Portal de Tickets: su texto, ícono, destino de
navegación y disponibilidad para todos los perfiles de usuario logueados.

## Requirements

### Requirement: Ítem "Notificaciones" visible y con destino correcto para todos los perfiles
`crearListadoTiposReclamosMenu()` (plantilla.js del Portal de Tickets) SHALL renderizar, para
cualquier usuario logueado, un ítem de sidebar con texto "Notificaciones" (icono `icon-bell`) y
`href="/abm/notificaciones"`, navegando en la misma pestaña (sin `target="_blank"`), en reemplazo
del ítem previo "Novedades" (que apuntaba a `/abm/helpDesk`).

#### Scenario: Usuario admin ve "Notificaciones" en el sidebar completo
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta para un usuario admin con sidebar completo
  (`_usuario.DE_CREAR === 1`, `_usuario.PROPIO === 1`)
- **THEN** el HTML de `#sidebar-nav` contiene un ítem con texto "Notificaciones" y
  `href="/abm/notificaciones"`, y no contiene ningún ítem con texto "Novedades" ni
  `href="/abm/helpDesk"`

#### Scenario: Usuario cliente ve "Notificaciones" en el sidebar
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta para un usuario cliente
  (`_usuario.DE_CREAR !== 1`)
- **THEN** el HTML de `#sidebar-nav` contiene el ítem "Notificaciones" con
  `href="/abm/notificaciones"`

#### Scenario: Click en "Notificaciones" navega in-place
- **WHEN** el usuario hace click en el ítem "Notificaciones" del sidebar
- **THEN** el navegador va a `/abm/notificaciones` en la misma pestaña, sin abrir una pestaña nueva
