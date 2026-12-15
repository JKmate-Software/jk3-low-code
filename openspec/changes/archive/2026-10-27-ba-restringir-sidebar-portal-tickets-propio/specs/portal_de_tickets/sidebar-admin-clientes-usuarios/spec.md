## MODIFIED Requirements

### Requirement: Ítems "Clientes" y "Usuarios" visibles solo para admin
`crearListadoTiposReclamosMenu()` (plantilla.js del Portal de Tickets) SHALL renderizar dentro de
`#sidebar-nav`, únicamente cuando `esAdmin` (`_usuario.DE_CREAR === 1`) es `true` y
`_usuario.PROPIO !== 0`, dos ítems de navegación: "Clientes" con `href="/abm/clientes"` y
"Usuarios" con `href="/abm/usuarios"`. Cuando `esAdmin` es `false`, o cuando `esAdmin` es `true`
pero `_usuario.PROPIO === 0`, ninguno de los dos ítems debe aparecer en el HTML generado.

#### Scenario: Usuario admin ve los accesos a Clientes y Usuarios
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR === 1` y
  `_usuario.PROPIO !== 0`
- **THEN** el HTML de `#sidebar-nav` incluye un ítem con `href="/abm/clientes"` y otro con
  `href="/abm/usuarios"`

#### Scenario: Usuario no-admin no ve los accesos a Clientes y Usuarios
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR !== 1`
- **THEN** el HTML de `#sidebar-nav` no contiene ningún ítem con `href="/abm/clientes"` ni con
  `href="/abm/usuarios"`

#### Scenario: Usuario admin con PROPIO=0 no ve los accesos a Clientes y Usuarios
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR === 1` y
  `_usuario.PROPIO === 0`
- **THEN** el HTML de `#sidebar-nav` no contiene ningún ítem con `href="/abm/clientes"` ni con
  `href="/abm/usuarios"`
