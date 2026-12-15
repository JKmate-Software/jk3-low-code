**Tarea JKmate:** #6346 -- Sidebar con scroll innecesario en resoluciones chicas

## Why

En resoluciones de pantalla chicas (notebooks de baja resolución, ventanas achicadas), el
contenido del sidebar del Portal de Tickets (`#sidebar-nav`) excede el alto disponible y aparece
una barra de scroll vertical interna. Se ve poco prolijo y no está contemplado por las specs
existentes de `sidebar-ux` (que solo cubren ancho, tooltips y transición), por lo que conviene
resolverlo ahora con un enfoque responsivo explícito.

## What Changes

- Ajustar el layout/CSS del sidebar (`#sidebar-nav`) para que, en las resoluciones de pantalla
  chicas donde hoy aparece scroll vertical, todo el contenido entre sin necesidad de scroll.
- Introducir un enfoque responsivo (p. ej. compactar espaciados/alturas de los ítems a partir de
  un breakpoint de alto de viewport) en vez de permitir el overflow con scroll.
- No se modifica el contenido ni la funcionalidad de los ítems del menú, ni el comportamiento ya
  cubierto por `sidebar-ux`, `sidebar-admin-clientes-usuarios`, `sidebar-dashboards-admin` o
  `sidebar-mi-agenda`.

## Capabilities

### New Capabilities
- `portal_de_tickets/sidebar-sin-scroll-resoluciones-chicas`: comportamiento responsivo del alto
  del sidebar en resoluciones de pantalla chicas, para que el contenido entre completo sin scroll
  vertical.

### Modified Capabilities
(ninguna — `sidebar-ux` cubre ancho/tooltips/transición, no el alto en resoluciones chicas; no se
le modifican requirements existentes)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (y
  `plantilla.html`/`plantilla.js` si hace falta tocar marcado o breakpoints desde JS) — layout del
  sidebar (`#sidebar-nav`).
- **Tools MCP:** ninguna estructural — es un cambio de CSS/layout de una plantilla, no de un
  formulario con `form.json`/`form.html` generado; no aplica `crear_control`/`modificar_control`
  ni el protocolo de `compilar_y_previsualizar`.
- **Cambios de BD:** sin cambios de esquema.
- **Dependencias nuevas:** ninguna — no se usa ningún webservice/browser/reporte adicional.
