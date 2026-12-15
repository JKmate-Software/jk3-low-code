## Purpose

Da a los usuarios admin del Portal de Tickets acceso directo desde el sidebar a los ABM
administrativos de Clientes y Usuarios, sin necesidad de conocer sus URLs de memoria.

## ADDED Requirements

### Requirement: Ítems "Clientes" y "Usuarios" visibles solo para admin
`crearListadoTiposReclamosMenu()` (plantilla.js del Portal de Tickets) SHALL renderizar dentro de
`#sidebar-nav`, únicamente cuando `esAdmin` (`_usuario.DE_CREAR === 1`) es `true`, dos ítems de
navegación: "Clientes" con `href="/abm/clientes"` y "Usuarios" con `href="/abm/usuarios"`. Cuando
`esAdmin` es `false`, ninguno de los dos ítems debe aparecer en el HTML generado.

#### Scenario: Usuario admin ve los accesos a Clientes y Usuarios
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR === 1`
- **THEN** el HTML de `#sidebar-nav` incluye un ítem con `href="/abm/clientes"` y otro con
  `href="/abm/usuarios"`

#### Scenario: Usuario no-admin no ve los accesos a Clientes y Usuarios
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR !== 1`
- **THEN** el HTML de `#sidebar-nav` no contiene ningún ítem con `href="/abm/clientes"` ni con
  `href="/abm/usuarios"`

### Requirement: Markup y navegación consistentes con el resto del sidebar
Cada ítem SHALL usar el mismo patrón markup que los demás ítems del sidebar (`nav-link d-flex
align-items-center` + `sidebar-icon icon-*` + `span.ocultar-al-contraer`), con una clase `icon-*`
ya existente en el set de íconos de la plantilla, y SHALL abrir su `href` en una pestaña nueva
(`target="_blank"`) al hacer click, sin confirmación ni paso intermedio.

#### Scenario: Click en el ítem navega al ABM correcto
- **WHEN** un usuario admin hace click en el ítem "Clientes" o en el ítem "Usuarios"
- **THEN** se abre una pestaña nueva en `/abm/clientes` o `/abm/usuarios` respectivamente

### Requirement: Resto del sidebar sin cambios
El resto de las secciones e ítems del sidebar (orden, visibilidad condicionada por `esAdmin` de
"Mis Tareas", "Factura proveedor" y "Dashboards", contenido de "Informacion") SHALL permanecer sin
cambios de comportamiento respecto del sidebar actual.

#### Scenario: Secciones existentes conservan su comportamiento
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta para cualquier usuario (admin o no-admin)
- **THEN** las secciones y la visibilidad condicionada ya existentes se comportan igual que antes
  de agregar los ítems "Clientes" y "Usuarios"
