## 1. Topbar: link del avatar hacia Perfil

- [x] 1.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.html` (~línea 106), convertir el
  `<div class="d-flex contenedor-perfil align-items-center">` en
  `<a href="/abm/perfil_usuario_tickets" class="d-flex contenedor-perfil align-items-center text-decoration-none">`
  (mismo contenido interno -- ícono/iniciales + `#lblusuariologue` -- sin handler JS, ruta fija).
  Verificar visualmente que el bloque se sigue viendo igual (no es un `<button>`, no rompe estilos
  existentes de `.contenedor-perfil`).

## 2. Sidebar completo: ítem "Perfil" y reordenamiento

- [x] 2.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, función
  `crearListadoTiposReclamosMenu()` (bloque no-`propioLimitado`, ~línea 628), mover el link de
  "Factura proveedor" (hoy el último `<a>` dentro del primer `<li>`, visible solo si `esAdmin`) para
  que quede antes del ítem "Perfil" nuevo, y agregar un `<a class="nav-link">` "Perfil"
  (`href="/abm/perfil_usuario_tickets"`, ícono `icon-user` o similar ya usado en el sistema)
  inmediatamente antes del `<a>` de "Notificaciones", de forma que el orden final de ese `<li>` sea:
  Panel principal, Nuevo ticket, Mis tickets, Mi agenda, (si `esAdmin`: Mis Tareas), (si `!esAdmin`:
  Mis facturas), Guías y ayuda, (si `esAdmin`: Factura proveedor), Perfil, Notificaciones.
- [x] 2.2 Verificar con una lectura del archivo (`grep`/abrir `plantilla.js`) que "Perfil" quedó
  inmediatamente antes de "Notificaciones" y que "Notificaciones" sigue siendo el último `<a>` del
  bloque, tanto para el caso admin como cliente.

## 3. Sidebar reducido (PROPIO=0): ítem "Perfil" y reordenamiento

- [x] 3.1 En la misma función, bloque `propioLimitado` (~línea 608-617), agregar un `<a
  class="nav-link">` "Perfil" (`href="/abm/perfil_usuario_tickets"`) y reordenar el bloque para que
  quede: Mi agenda, Mis Tareas, Guías y ayuda, Perfil, Notificaciones (hoy es Mi agenda, Mis Tareas,
  Notificaciones, Guías y ayuda).
- [x] 3.2 En el guard de navegación del mismo bloque (~línea 600), agregar
  `/abm/perfil_usuario_tickets` al array `rutasPermitidas`.
- [x] 3.3 Verificar con una lectura del archivo que `rutasPermitidas` incluye la nueva ruta y que el
  orden de los 5 ítems del sidebar reducido coincide con el de la tarea 3.1.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar `playwright/specs/portalTicketsSidebar.spec.js` -- test existente en línea
  ~343 ("con sesión interna PROPIO=0, el sidebar muestra únicamente...") -- para reflejar los 5
  ítems esperados en el orden nuevo: `['Mi agenda', 'Mis Tareas', 'Guias y ayuda', 'Perfil',
  'Notificaciones']`, y verificar que el test pasa.
- [x] 4.2 Agregar un test nuevo en el mismo spec que, con sesión admin y sesión cliente (sidebar
  completo), verifique que el ítem "Perfil" aparece inmediatamente antes de "Notificaciones" y que
  "Notificaciones" es el último ítem renderizado, y verificar que el test pasa.
- [x] 4.3 Agregar un test que verifique que el bloque `.contenedor-perfil` del topbar es un link con
  `href="/abm/perfil_usuario_tickets"` y que, al hacer click, navega a esa URL -- cubrir sesión
  admin/cliente y sesión interna PROPIO=0 (confirmando que esta última NO es redirigida por el guard
  de `restriccion-navegacion-propio`) -- y verificar que el test pasa.

Correr únicamente los tests nuevos/modificados de este spec con `-g` (no la suite completa de
`playwright/`), y confirmar con el desarrollador antes de ejecutarlos.
