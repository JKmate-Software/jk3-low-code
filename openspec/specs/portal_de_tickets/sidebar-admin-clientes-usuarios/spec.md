# sidebar-admin-clientes-usuarios Specification

## Purpose

Da a los usuarios admin del Portal de Tickets acceso directo desde el sidebar a los ABM
administrativos de Clientes y Usuarios, sin necesidad de conocer sus URLs de memoria.

## Requirements

### Requirement: Ítems "Clientes" y "Usuarios" visibles solo para admin
`crearListadoTiposReclamosMenu()` (plantilla.js del Portal de Tickets) SHALL renderizar dentro de
`#sidebar-nav`, únicamente cuando `esAdmin` (`_usuario.DE_CREAR === 1`) es `true` y
`_usuario.PROPIO !== 0`, tres ítems de navegación en este orden: "Clientes" con
`href="/abm/clientes"`, "Usuarios" con `href="/abm/usuarios"` e, inmediatamente debajo de
"Usuarios", "Artículos Helpdesk" con `href="/abm/articulosHelpdesk"`. Cuando `esAdmin` es `false`,
o cuando `esAdmin` es `true` pero `_usuario.PROPIO === 0`, ninguno de los tres ítems debe aparecer
en el HTML generado.

#### Scenario: Usuario admin ve los accesos a Clientes y Usuarios
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR === 1` y
  `_usuario.PROPIO !== 0`
- **THEN** el HTML de `#sidebar-nav` incluye un ítem con `href="/abm/clientes"`, otro con
  `href="/abm/usuarios"` y, inmediatamente después de este último, otro con
  `href="/abm/articulosHelpdesk"`

#### Scenario: Usuario no-admin no ve los accesos a Clientes y Usuarios
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR !== 1`
- **THEN** el HTML de `#sidebar-nav` no contiene ningún ítem con `href="/abm/clientes"`, con
  `href="/abm/usuarios"` ni con `href="/abm/articulosHelpdesk"`

#### Scenario: Usuario admin con PROPIO=0 no ve los accesos a Clientes y Usuarios
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR === 1` y
  `_usuario.PROPIO === 0`
- **THEN** el HTML de `#sidebar-nav` no contiene ningún ítem con `href="/abm/clientes"`, con
  `href="/abm/usuarios"` ni con `href="/abm/articulosHelpdesk"`

### Requirement: Markup y navegación consistentes con el resto del sidebar
Cada ítem (incluyendo "Artículos Helpdesk") SHALL usar el mismo patrón markup que los demás ítems
del sidebar (`nav-link d-flex align-items-center` + `sidebar-icon icon-*` + `span.ocultar-al-contraer`),
con una clase `icon-*` ya existente en el set de íconos de la plantilla, y SHALL abrir su `href` en
una pestaña nueva (`target="_blank"`) al hacer click, sin confirmación ni paso intermedio.

#### Scenario: Click en el ítem navega al ABM correcto
- **WHEN** un usuario admin hace click en el ítem "Clientes", "Usuarios" o "Artículos Helpdesk"
- **THEN** se abre una pestaña nueva en `/abm/clientes`, `/abm/usuarios` o `/abm/articulosHelpdesk`
  respectivamente

### Requirement: Resto del sidebar sin cambios
El resto de las secciones e ítems del sidebar (orden, visibilidad condicionada por `esAdmin` de
"Mis Tareas", "Factura proveedor" y "Dashboards", contenido de "Informacion") SHALL permanecer sin
cambios de comportamiento respecto del sidebar actual.

#### Scenario: Secciones existentes conservan su comportamiento
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta para cualquier usuario (admin o no-admin)
- **THEN** las secciones y la visibilidad condicionada ya existentes se comportan igual que antes
  de agregar el ítem "Artículos Helpdesk"
