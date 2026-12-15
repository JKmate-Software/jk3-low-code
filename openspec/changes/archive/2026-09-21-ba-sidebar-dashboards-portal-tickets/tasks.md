## 1. Implementación

- [x] 1.1 Ubicar en `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, dentro de
  `crearListadoTiposReclamosMenu()`, el `</li>` que cierra el `nav-item` de "Modulos del portal" y el
  `<li class="sidebar-titulo mt-2 pl-4">Informacion</li>` que le sigue (ambos dentro del mismo
  `div.sidebar-fixed`, ver design.md - Decisions), y confirmar que siguen en el mismo lugar relativo
  al patrón `${esAdmin ? ... : ''}` usado por "Mis Tareas"/"Factura proveedor" antes de editar.
- [x] 1.2 Insertar entre esos dos elementos un bloque `${esAdmin ? `...` : ''}` con
  `<li class="sidebar-titulo mt-2 pl-4">Dashboards</li>` seguido de
  `<li class="nav-item sidebar-item">` conteniendo un único `<a class="nav-link d-flex
  align-items-center" href="/abm/dashboardDesarrollo">` con `<div class="sidebar-icon icon-XXX
  ps-4"></div>` y `<span class="ms-2 ocultar-al-contraer">Estadisticas de equipo</span>`, y verificar
  que el archivo sigue siendo JS válido (sin errores de sintaxis al cargar la plantilla).
- [x] 1.3 Confirmar la clase de ícono a usar: buscar el CSS/webfont global que define el set
  `icon-*` (fuera de esta plantilla) y verificar si existe una clase más específica que
  `icon-layout-dashboard` (ver design.md - Decisions para candidatos); si no se encuentra evidencia
  de una mejor, usar `icon-layout-dashboard` como fallback. No inventar una clase nueva.

## 2. Verificación

- [x] 2.1 Verificación manual: cargar el Portal de Tickets logueado como usuario admin
  (`_usuario.DE_CREAR === 1`) y confirmar visualmente que aparece la sección "Dashboards" entre
  "Modulos del portal" e "Informacion", con un único item "Estadisticas de equipo" que al hacer click
  navega a `/abm/dashboardDesarrollo` — adjuntar captura o descripción explícita de lo visto.
- [x] 2.2 Verificación manual: cargar el Portal de Tickets logueado como usuario no-admin y confirmar
  que la sección "Dashboards" no aparece en absoluto (ni título ni item) — adjuntar captura o
  descripción explícita de lo visto.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Crear `playwright/specs/portalTicketsSidebar.spec.js` cubriendo: (a) con sesión admin, el
  sidebar del Portal de Tickets muestra la sección "Dashboards" (título + item "Estadisticas de
  equipo") entre "Modulos del portal" e "Informacion", y el link navega a
  `/abm/dashboardDesarrollo`; (b) con sesión no-admin, la sección "Dashboards" no está presente en el
  DOM del sidebar. Correr la spec y confirmar que pasa en verde contra la instancia local.
