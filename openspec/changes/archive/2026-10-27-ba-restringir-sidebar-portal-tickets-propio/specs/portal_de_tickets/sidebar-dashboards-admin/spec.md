## MODIFIED Requirements

### Requirement: Sección "Dashboards" visible solo para admin
`crearListadoTiposReclamosMenu()` (plantilla.js del Portal de Tickets) SHALL renderizar dentro de
`#sidebar-nav` una sección con título "Dashboards" (misma clase `sidebar-titulo` que "Modulos del
portal" e "Informacion"), ubicada entre el bloque de items de "Modulos del portal" y el título
"Informacion", únicamente cuando `esAdmin` (`_usuario.DE_CREAR === 1`) es `true` y
`_usuario.PROPIO !== 0`. Cuando `esAdmin` es `false`, o cuando `esAdmin` es `true` pero
`_usuario.PROPIO === 0`, ni el título ni ningún item de la sección deben aparecer en el HTML
generado.

#### Scenario: Usuario admin ve la sección Dashboards
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR === 1` y
  `_usuario.PROPIO !== 0`
- **THEN** el HTML de `#sidebar-nav` incluye un `<li class="sidebar-titulo ...">Dashboards</li>`
  ubicado después del bloque de "Modulos del portal" y antes del `<li class="sidebar-titulo
  ...">Informacion</li>`

#### Scenario: Usuario no-admin no ve la sección Dashboards
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR !== 1`
- **THEN** el HTML de `#sidebar-nav` no contiene ningún elemento con el texto "Dashboards"

#### Scenario: Usuario admin con PROPIO=0 no ve la sección Dashboards
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR === 1` y
  `_usuario.PROPIO === 0`
- **THEN** el HTML de `#sidebar-nav` no contiene ningún elemento con el texto "Dashboards"
