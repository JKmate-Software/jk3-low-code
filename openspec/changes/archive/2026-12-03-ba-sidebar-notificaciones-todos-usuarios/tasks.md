## 1. Ítem "Notificaciones" en el sidebar completo

- [x] 1.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, función
  `crearListadoTiposReclamosMenu()` (~línea 441), cambiar el ítem "Novedades" (icono `icon-bell`,
  `href="/abm/helpDesk"`, `target="_blank"`) por texto "Notificaciones", `href="/abm/notificaciones"`
  y sin `target="_blank"` (navegación in-place, igual que la campana del topbar). Verificar
  revisando el HTML generado por la función (o inspeccionando el DOM del sidebar) que el ítem dice
  "Notificaciones" y apunta a `/abm/notificaciones`.

## 2. Sidebar reducido para `propioLimitado`

- [x] 2.1 En el mismo archivo, bloque del sidebar reducido armado cuando `propioLimitado` es
  `true` (~líneas 399-421, `esAdmin = _usuario.DE_CREAR === 1`,
  `propioLimitado = esAdmin && _usuario.PROPIO === 0`), agregar el ítem "Notificaciones" junto a
  "Mi agenda", "Mis Tareas" y "Guías y ayuda". Verificar que el HTML de `#sidebar-nav` para este
  caso contiene exactamente esos 4 ítems y ningún otro.
- [x] 2.2 En el guard de navegación por URL directa de `propioLimitado` (mismo archivo, ver
  `portal_de_tickets/restriccion-navegacion-propio`), sumar `/abm/notificaciones` a las rutas
  permitidas sin redirección. Verificar que navegar manualmente a `/abm/notificaciones` como
  usuario `propioLimitado` no dispara la redirección a "Mi agenda".

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar `playwright/specs/portalTicketsSidebar.spec.js`: ajustar cualquier caso que
  busque el texto/href de "Novedades" (`/abm/helpDesk`) para que valide en su lugar "Notificaciones"
  (`/abm/notificaciones`), para un usuario con sidebar completo.
- [x] 3.2 Sumar un caso que loguea un usuario `propioLimitado` (`esAdmin=1`, `PROPIO=0`) y verifica
  que el sidebar reducido muestra exactamente "Mi agenda", "Mis Tareas", "Notificaciones" y "Guías
  y ayuda".
- [x] 3.3 Sumar un caso que, logueado como `propioLimitado`, navega directamente a
  `/abm/notificaciones` por URL y verifica que NO es redirigido a "Mi agenda".
