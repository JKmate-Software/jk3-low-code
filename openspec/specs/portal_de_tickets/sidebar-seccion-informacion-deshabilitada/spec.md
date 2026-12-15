# sidebar-seccion-informacion-deshabilitada Specification

## Purpose

Documenta que la sección "Informacion" del sidebar del Portal de Tickets (título + los 3 ítems
placeholder deshabilitados) deja de renderizarse en el HTML generado, manteniendo su código fuente
comentado dentro de `plantilla.js` para poder reactivarla más adelante sin reescribirla.

## Requirements

### Requirement: Sección "Informacion" oculta del sidebar
`crearListadoTiposReclamosMenu()` (plantilla.js del Portal de Tickets) SHALL NOT renderizar dentro
de `#sidebar-nav` el `<li class="sidebar-titulo ...">Informacion</li>` ni los 3 ítems placeholder
deshabilitados (Pendientes/Historial/Configuracion) que lo acompañaban, para ningún usuario
(admin o no-admin).

#### Scenario: Usuario admin no ve la sección Informacion
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR === 1`
- **THEN** el HTML de `#sidebar-nav` no contiene ningún elemento con el texto "Informacion" ni los
  ítems "Pendientes", "Historial" o "Configuracion"

#### Scenario: Usuario no-admin no ve la sección Informacion
- **WHEN** `crearListadoTiposReclamosMenu()` se ejecuta con `_usuario.DE_CREAR !== 1`
- **THEN** el HTML de `#sidebar-nav` no contiene ningún elemento con el texto "Informacion" ni los
  ítems "Pendientes", "Historial" o "Configuracion"

### Requirement: Código de la sección preservado y comentado
El bloque de código que arma la sección "Informacion" (título `<li class="sidebar-titulo ...">` y
el `<div class="sidebar-scroll">` con los 3 ítems deshabilitados) SHALL permanecer presente como
comentario dentro de `crearListadoTiposReclamosMenu()` en `plantilla.js`, sin ser eliminado del
archivo.

#### Scenario: El bloque sigue existiendo como comentario en el archivo fuente
- **WHEN** se inspecciona el código fuente de `crearListadoTiposReclamosMenu()` en `plantilla.js`
- **THEN** el bloque HTML de la sección "Informacion" (título + los 3 ítems) está presente dentro
  de un comentario de JavaScript, en vez de haber sido borrado
