**Tarea JKmate:** #5994 -- Agregar seccion "Dashboards" en el sidebar del Portal de Tickets (solo admin)

## Why

Hoy el formulario `dashboardDesarrollo` (`/abm/dashboardDesarrollo`) ya existe pero no tiene ningún
punto de entrada desde el Portal de Tickets: un admin que quiere consultarlo tiene que conocer la
URL de memoria. El sidebar de la plantilla "Portal de Tickets" ya soporta ocultar/mostrar secciones
según el rol (`esAdmin`), así que agregar un acceso directo ahí es la forma natural de exponerlo sin
tocar el formulario en sí.

## What Changes

- Agregar una nueva sección "Dashboards" en el sidebar del Portal de Tickets, con el mismo patrón de
  título (`sidebar-titulo`) que las secciones "Modulos del portal" e "Informacion", ubicada entre
  ambas.
- La sección completa (título + item) se muestra únicamente cuando `esAdmin` es `true`, reusando el
  patrón condicional `${esAdmin ? ... : ''}` ya usado en la misma función para "Mis Tareas" y
  "Factura proveedor".
- Agregar dentro de esa sección un único item cuyo link navegue a `/abm/dashboardDesarrollo`, con un
  ícono existente del set `icon-*` de la plantilla (a confirmar cuál durante el diseño).
- No se agregan más links a la sección todavía, ni se modifica el formulario `dashboardDesarrollo`,
  ni se toca la lógica `esAdmin` existente o el resto de las secciones del sidebar.

## Capabilities

### New Capabilities
- `portal_de_tickets/sidebar-dashboards-admin`: sección "Dashboards" del sidebar del Portal de
  Tickets, visible solo para usuarios admin, con un link a `/abm/dashboardDesarrollo`.

### Modified Capabilities
(ninguna -- no hay specs existentes sobre el sidebar del Portal de Tickets)

## Impact

- **Código/plantilla afectada**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, función
  `crearListadoTiposReclamosMenu()` (template literal que arma `#sidebar-nav`). `plantilla.html` no
  se toca -- el sidebar se genera dinámicamente en JS.
- **Tools MCP**: ninguna -- este cambio es edición directa de JS dentro de una plantilla ya montada
  (no crea/modifica controles, eventos ni estructura vía MCP de formularios). Si la plantilla
  requiere un paso de compilación propio, se sigue el mismo protocolo de
  `compilar_y_previsualizar`/lectura fresca que para formularios, aplicado a la plantilla.
- **Cambios de BD**: sin cambios de esquema -- no se crea, altera ni consulta ningún objeto nuevo de
  base de datos.
- **Dependencias nuevas**: ninguna -- el destino (`/abm/dashboardDesarrollo`) es una ruta de
  formulario existente, no un webservice/browser/reporte a linkear.
- **Formulario relacionado (solo lectura)**: `JK3-ADA/Forms/170421184-dashboardDesarrollo` -- no se
  modifica, solo se referencia como destino del link.
