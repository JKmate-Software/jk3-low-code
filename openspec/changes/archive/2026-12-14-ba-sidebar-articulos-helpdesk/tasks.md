## 1. Sidebar del Portal de Tickets: acceso a Artículos Helpdesk

- [x] 1.1 Editar `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`: dentro de la sección
      "Administración" del bloque `${esAdmin ? ... : ''}` de `crearListadoTiposReclamosMenu()`,
      agregar un tercer ítem `nav-link` "Artículos Helpdesk" → `/abm/articulosHelpdesk`,
      inmediatamente después del ítem "Usuarios", con el mismo patrón markup (`sidebar-icon
      icon-*` con un ícono ya existente en el set de la plantilla + `span.ocultar-al-contraer`) y
      el mismo `target="_blank"` que "Clientes" y "Usuarios". Verificar visualmente el diff de la
      sección antes de guardar.

## 2. Testing

- [x] 2.1 Testing automatizado (Playwright): actualizar `playwright/specs/portalTicketsSidebar.spec.js`
      sumando casos para "Artículos Helpdesk" en la sección "Administración" — visible y en tercera
      posición (debajo de "Usuarios") para un usuario admin, click navega a
      `/abm/articulosHelpdesk`, y ausente para un usuario no-admin — siguiendo el mismo patrón que
      los casos ya existentes de "Clientes"/"Usuarios" en ese spec.
- [x] 2.2 Correr únicamente los tests nuevos/modificados de `portalTicketsSidebar.spec.js` (filtrando
      por título con `-g`, no la suite completa) y confirmar que pasan contra la instancia real.
