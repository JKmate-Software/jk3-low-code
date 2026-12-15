**Tarea JKmate:** #6673 — Sidebar: agregar dashboards Detalle x Desarrollador y Documentación de Procesos, comentar dashboard de Información

## Why

El equipo de desarrollo necesita acceso directo desde el sidebar del Portal de Tickets a los
formularios `abm/dashboardDetallexDesarrollador` y `abm/dashboardDocumentacionProcesos`, que ya
existen (`170771187-dashboardDetallexDesarrollador`, `170771186-dashboardDocumentacionProcesos`)
pero hoy no se navegan desde ningún lado. Al mismo tiempo, la sección "Informacion" del sidebar
(con 3 ítems placeholder deshabilitados: Pendientes/Historial/Configuracion, sin funcionalidad
real desde que existe) deja de mostrarse para no competir visualmente con los accesos reales, sin
borrar el código para poder reactivarla más adelante.

## What Changes

- Se agregan dos ítems de navegación nuevos dentro de la sección "Dashboards" del sidebar (la misma
  sección que ya contiene "Estadisticas de equipo" → `/abm/dashboardDesarrollo`), visible solo para
  `esAdmin` (`_usuario.DE_CREAR === 1`) y `_usuario.PROPIO !== 0`:
  - "Detalle por desarrollador" → `/abm/dashboardDetallexDesarrollador`
  - "Documentación de Procesos" → `/abm/dashboardDocumentacionProcesos`
- Se comenta (no se elimina) el bloque HTML de la sección "Informacion" (título + los 3 ítems
  placeholder deshabilitados) dentro de `crearListadoTiposReclamosMenu()`, dejándolo disponible
  para reactivar más adelante con un `git`/historial o descomentando.

## Capabilities

### New Capabilities
- `portal_de_tickets/sidebar-seccion-informacion-deshabilitada`: documenta que la sección
  "Informacion" del sidebar (título + ítems placeholder) queda oculta/comentada en el HTML
  generado, sin alterar el resto del sidebar.

### Modified Capabilities
- `portal_de_tickets/sidebar-dashboards-admin`: la sección "Dashboards" pasa de contener
  exactamente un ítem (`dashboardDesarrollo`) a contener tres ítems (se agregan
  `dashboardDetallexDesarrollador` y `dashboardDocumentacionProcesos`), bajo la misma condición de
  visibilidad (`esAdmin` y `PROPIO !== 0`) ya vigente.

## Impact

- **Código afectado**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, función
  `crearListadoTiposReclamosMenu()` (líneas ~284-306 del archivo actual) — template de plataforma,
  no un formulario Low-Code, por lo que se edita el `.js` directo (no aplican las tools MCP
  `crear_control`/`modificar_control` ni `compilar_y_previsualizar`).
- **Tools MCP**: ninguna — no hay estructura de formulario involucrada.
- **Base de datos**: sin cambios de esquema. No hay tareas de BD en este change.
- **Dependencias**: sin webservices/browsers/reportes nuevos a declarar — los dos dashboards ya
  existen como formularios propios con sus propias dependencias.
