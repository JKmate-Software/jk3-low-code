**Tarea JKmate:** #6479 -- Restringir sidebar Portal de Tickets para usuarios internos con PROPIO=0

## Why

El Portal de Tickets muestra a cualquier usuario interno (`esAdmin=1`) el sidebar completo
(tickets, dashboards, administración de Clientes/Usuarios), sin distinguir si ese usuario es
propio de la empresa o un tercerizado/externo (`_usuario.PROPIO=0`). Hoy no hay forma de limitar
la navegación de estos usuarios externos a solo lo que les corresponde ("Mi agenda", "Mis Tareas",
"Guías y ayuda"), ni de impedir que accedan por URL directa a secciones que no deberían ver.

## What Changes

- En `crearListadoTiposReclamosMenu()` (plantilla.js del Portal de Tickets), cuando `esAdmin` es
  `true` y `_usuario.PROPIO === 0`, el sidebar renderiza únicamente "Mi agenda", "Mis Tareas" y
  "Guías y ayuda" -- se ocultan "Panel principal", "Nuevo ticket", "Mis tickets", "Novedades",
  "Factura proveedor", la sección "Dashboards" y la sección "Administración" (Clientes, Usuarios).
- Se agrega un guard de navegación en plantilla.js (misma carga por página) que, para ese mismo
  caso (`esAdmin=1` y `PROPIO=0`), redirige a `/abm/agendaEventoTickets` si la URL actual no es una
  de las tres rutas permitidas.
- **Modificación de requisito existente**: las secciones ya especificadas
  `sidebar-admin-clientes-usuarios` y `sidebar-dashboards-admin` (hoy visibles con solo
  `esAdmin=true`) agregan una condición adicional: también requieren `PROPIO !== 0`.
- Ningún cambio para usuarios con `PROPIO=1` (o sin `PROPIO=0` explícito) ni para clientes externos
  (`esAdmin=0`).

## Capabilities

### New Capabilities
- `portal_de_tickets/restriccion-navegacion-propio`: sidebar reducido a 3 ítems + guard de
  redirección por URL directa, para usuarios internos con `PROPIO=0`.

### Modified Capabilities
- `portal_de_tickets/sidebar-admin-clientes-usuarios`: los ítems "Clientes" y "Usuarios" dejan de
  mostrarse también cuando `_usuario.PROPIO === 0`, aunque `esAdmin` sea `true`.
- `portal_de_tickets/sidebar-dashboards-admin`: la sección "Dashboards" deja de mostrarse también
  cuando `_usuario.PROPIO === 0`, aunque `esAdmin` sea `true`.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, función
  `crearListadoTiposReclamosMenu()` (líneas ~222-277) y el flujo de carga de página donde hoy se
  invoca `marcarNavItemActivo()`/`crearListadoTiposReclamosMenu()`.
- **Tools MCP**: ninguna -- este cambio es edición directa de JS de plantilla, no de estructura de
  formulario (no aplica `crear_control`/`modificar_control` ni equivalentes).
- **Cambios de BD**: sin cambios de esquema. Se asume que `_usuario.PROPIO` ya existe y llega
  correctamente desde el login; el desarrollador debe verificarlo en runtime
  (`console.log(_usuario)`) antes de implementar, y frenar si no está disponible.
- **Dependencias nuevas**: ninguna a declarar en `dependencias.json` -- no se linkea ningún
  webservice/browser/reporte nuevo.
- **Nota de verificación**: se confirmó contra `plantilla.js` real (líneas 230-282) que el href de
  "Mi agenda" para `esAdmin=true` es efectivamente `/abm/agendaEventoTickets`, igual que indica la
  tarea. El spec archivado `portal_de_tickets/sidebar-mi-agenda` documenta `/abm/agendaEvento` --
  queda desactualizado respecto del código actual; no se corrige en este change (fuera de
  alcance), solo se deja registrado para no arrastrar el dato viejo al implementar.
