# sidebar-dashboards-admin Specification

## Purpose

Da a los usuarios admin del Portal de Tickets un acceso directo desde el sidebar a los dashboards
internos (hoy solo `dashboardDesarrollo`), sin exponerlo a usuarios no-admin.

## Requirements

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

### Requirement: Link a dashboardDesarrollo dentro de la sección
La sección "Dashboards" SHALL contener tres ítems de navegación (`<a>`), con el mismo patrón
markup que los demás items del sidebar (`nav-link d-flex align-items-center` + `sidebar-icon
icon-*` + `span.ocultar-al-contraer`), usando clases `icon-*` ya existentes en el set de íconos de
la plantilla:
- Uno con `href` apuntando a `/abm/dashboardDesarrollo` (texto "Estadisticas de equipo").
- Uno con `href` apuntando a `/abm/dashboardDetallexDesarrollador` (texto "Detalle por
  desarrollador").
- Uno con `href` apuntando a `/abm/dashboardDocumentacionProcesos` (texto "Documentación de
  Procesos").

#### Scenario: El link del item navega al formulario correcto
- **WHEN** un usuario admin hace click en el item "Estadisticas de equipo" de la sección
  "Dashboards"
- **THEN** el navegador navega a `/abm/dashboardDesarrollo`

#### Scenario: El link de Detalle por desarrollador navega al formulario correcto
- **WHEN** un usuario admin hace click en el item "Detalle por desarrollador" de la sección
  "Dashboards"
- **THEN** el navegador navega a `/abm/dashboardDetallexDesarrollador`

#### Scenario: El link de Documentación de Procesos navega al formulario correcto
- **WHEN** un usuario admin hace click en el item "Documentación de Procesos" de la sección
  "Dashboards"
- **THEN** el navegador navega a `/abm/dashboardDocumentacionProcesos`

### Requirement: Resto del sidebar sin cambios
El resto de las secciones e items del sidebar (orden, visibilidad condicionada por `esAdmin` de
"Mis Tareas" y "Factura proveedor", contenido de "Informacion") SHALL permanecer sin cambios de
comportamiento respecto del sidebar actual.

#### Scenario: Secciones existentes conservan su comportamiento
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta para cualquier usuario (admin o no-admin)
- **THEN** las secciones "Modulos del portal" e "Informacion", y la visibilidad condicionada de
  "Mis Tareas" y "Factura proveedor", se comportan igual que antes de agregar la sección
  "Dashboards"
