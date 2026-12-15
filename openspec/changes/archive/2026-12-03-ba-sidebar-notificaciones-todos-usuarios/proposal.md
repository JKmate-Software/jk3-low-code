**Tarea JKmate:** #7102 -- Sidebar Portal de Tickets: reemplazar "Novedades" por "Notificaciones" para todos los usuarios

## Why

El sidebar del Portal de Tickets muestra un ítem "Novedades" que apunta a `/abm/helpDesk` y no
está disponible para el subconjunto de usuarios internos tercerizados/externos (`propioLimitado`).
Ya existe un formulario `abm/notificaciones` y una campana de notificaciones funcional en el
topbar que ya navega ahí sin restricción de rol -- el sidebar debe ofrecer el mismo acceso, con el
nombre correcto, para todos los perfiles.

## What Changes

- Renombrar el ítem del sidebar "Novedades" (icono `icon-bell`) a "Notificaciones", cambiando su
  `href` de `/abm/helpDesk` a `/abm/notificaciones` y evaluando quitar `target="_blank"` (la
  campana del topbar ya navega in-place al mismo destino).
- Agregar este ítem también al sidebar reducido que se arma para `propioLimitado`
  (`esAdmin && _usuario.PROPIO === 0`), que hoy lo excluye junto con el resto de ítems no
  esenciales.

## Capabilities

### New Capabilities
- `portal_de_tickets/sidebar-notificaciones-todos-usuarios`: ítem "Notificaciones" del sidebar
  (texto, ícono, destino y disponibilidad para todos los perfiles, incluido `propioLimitado`).

### Modified Capabilities
- `portal_de_tickets/restriccion-navegacion-propio`: el sidebar reducido de `propioLimitado` pasa
  de 3 a 4 ítems ("Mi agenda", "Mis Tareas", "Guías y ayuda" + "Notificaciones"), y el guard de
  navegación por URL directa debe permitir también la ruta de `abm/notificaciones` para este
  subconjunto de usuarios.

## Impact

- **Código/formulario afectado:** `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, función
  `crearListadoTiposReclamosMenu()` (ítem "Novedades" ~línea 441; bloque de sidebar reducido para
  `propioLimitado` ~líneas 399-421).
- **Tools MCP:** ninguna -- es JS de plantilla editado directamente (no es un evento de
  formulario ni requiere `crear_control`/`modificar_control`; no aplica el protocolo de
  `compilar_y_previsualizar`, que es específico de formularios ABM).
- **Cambios de BD:** sin cambios de esquema.
- **Dependencias nuevas:** ninguna -- `abm/notificaciones` ya existe y ya está referenciado desde
  la campana de notificaciones del topbar de la misma plantilla.
- **Tests existentes:** `playwright/specs/portalTicketsSidebar.spec.js` -- ajustar casos que
  verifiquen el texto/href "Novedades" y sumar casos para el sidebar reducido de `propioLimitado`.
