## 1. Sección "Dashboards": agregar los dos ítems nuevos

- [x] 1.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, función
  `crearListadoTiposReclamosMenu()`, agregar dentro del bloque `<li class="sidebar-titulo
  ...">Dashboards</li>` (el mismo `${esAdmin ? ... : ''}` que hoy solo contiene
  "Estadisticas de equipo") dos ítems `<a>` nuevos con el mismo patrón markup
  (`nav-link d-flex align-items-center` + `sidebar-icon icon-*` + `span.ocultar-al-contraer`):
  uno a `/abm/dashboardDetallexDesarrollador` ("Detalle por desarrollador") y otro a
  `/abm/dashboardDocumentacionProcesos` ("Documentación de Procesos"). Verificar leyendo el diff
  que ambos quedan dentro del mismo `<li>` que "Estadisticas de equipo", bajo la misma condición
  `esAdmin`.

## 2. Sección "Informacion": comentar sin borrar

- [x] 2.1 En la misma función, comentar el bloque completo de la sección "Informacion": el
  `<li class="sidebar-titulo mt-2 pl-4">Informacion</li>` y el `<div class="sidebar-scroll">` con
  los 3 ítems deshabilitados (Pendientes/Historial/Configuracion) que le siguen — usando un
  comentario de bloque `/* ... */` con fecha y desarrollador (ver convención del repo: "no borrar
  código, comentarlo con fecha + desarrollador"), por ejemplo
  `// ba-sidebar-dashboards-detalle-documentacion (2026-11-05, BAUTISTAR): sección "Informacion"
  deshabilitada a pedido, ver tarea JKmate #6673. Descomentar para reactivar.`. Verificar que el
  `<div class="sidebar-fixed">` que la precede (con el cierre de la sección "Dashboards"/
  "Administración") sigue cerrando correctamente sin el bloque de "Informacion" activo — revisar
  que no quede HTML huérfano fuera del template string.

## 3. Verificación manual contra la instancia real

- [x] 3.1 Abrir el Portal de Tickets con un usuario admin (`DE_CREAR = 1`, `PROPIO != 0`) y
  confirmar visualmente que la sección "Dashboards" ahora muestra los 3 ítems ("Estadisticas de
  equipo", "Detalle por desarrollador", "Documentación de Procesos") y que ya no aparece el título
  "Informacion" ni sus 3 ítems placeholder. Pedir confirmación del desarrollador (captura o
  descripción explícita de lo visto). Confirmado por el desarrollador (2026-11-05): probado a mano,
  funciona correctamente (con el texto corregido a "Detalle por desarrollador").

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/portalTicketsSidebar.spec.js`, extender el test "con sesión admin,
  la sección Dashboards aparece entre Modulos del portal e Informacion y su link navega a
  dashboardDesarrollo" (o agregar casos nuevos junto a él) para cubrir los links
  `/abm/dashboardDetallexDesarrollador` y `/abm/dashboardDocumentacionProcesos` dentro de la misma
  sección "Dashboards", con los textos "Detalle por desarrollador" y "Documentación de Procesos"
  respectivamente — mismo patrón que el caso ya existente para "Estadisticas de equipo"
  (`#sidebar-nav a[href="..."]` visible + click navega a la URL esperada).
- [x] 4.2 Agregar un test que, con sesión admin, confirme que `#sidebar-nav .sidebar-titulo` ya no
  contiene ningún elemento con texto "Informacion" (`toHaveCount(0)`) y que no quedan en el DOM
  los links placeholder antes deshabilitados de esa sección.
- [x] 4.3 Correr `npx playwright test portalTicketsSidebar.spec.js` contra la instancia local y
  confirmar que los specs nuevos y los ya existentes en el archivo pasan en verde. Corrido
  2026-11-05 acotado a los 4 tests nuevos/modificados de este change (`--grep`): 4 passed.
