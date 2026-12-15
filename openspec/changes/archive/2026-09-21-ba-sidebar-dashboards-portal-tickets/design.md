## Context

`crearListadoTiposReclamosMenu()` (`JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, líneas
170-206) inyecta con `lastItem.before(...)` un único bloque HTML dentro de `#sidebar-nav` (el `<ul>`
estático de `plantilla.html`, que ya trae el título "Módulos del portal" como primer `<li
class="sidebar-titulo">`). Ese bloque son dos `<div>` consecutivos:

- `div.sidebar-fixed`: contiene el `<li class="nav-item sidebar-item">` con los links de "Modulos
  del portal" (líneas 177-192) y, ya dentro del mismo `div`, el título
  `<li class="sidebar-titulo mt-2 pl-4">Informacion</li>` (línea 193).
- `div.sidebar-scroll`: contiene el `<li class="nav-item sidebar-item">` con los links de
  "Informacion" (Pendientes/Historial/Configuracion, líneas 197-201).

La condición admin ya sigue un patrón repetido dentro del mismo template literal:
`${esAdmin ? `...` : ''}` (usado para "Mis Tareas" en la línea 181-183 y "Factura proveedor" en la
189-191). Ver proposal.md - Why para la motivación.

## Goals / Non-Goals

**Goals:**
- Insertar la sección "Dashboards" reusando exactamente el mismo patrón markup/condicional que ya
  usa la función para las demás secciones admin-only.
- Mantener el bloque dentro de `div.sidebar-fixed` (no crear un tercer `<div>`), ya que
  conceptualmente reemplaza el hueco entre "Modulos del portal" e "Informacion" dentro del mismo
  contenedor.

**Non-Goals:**
- No tocar `div.sidebar-scroll` ni las secciones "Informacion"/"Modulos del portal" existentes.
- No agregar un ícono nuevo a ningún set global (solo reusar uno ya existente).

## Decisions

- **Punto de inserción**: entre el `</li>` que cierra el `nav-item` de "Modulos del portal" (línea
  192 actual) y el `<li class="sidebar-titulo mt-2 pl-4">Informacion</li>` (línea 193 actual), ambos
  dentro de `div.sidebar-fixed`. Se agrega ahí un único `${esAdmin ? `...` : ''}` que envuelve tanto
  el título como el item, siguiendo el mismo patrón que "Mis Tareas"/"Factura proveedor" (si mañana
  se agregan más links a la sección, todos entran en el mismo `<li class="nav-item sidebar-item">`,
  no en `<li>` separados, igual que "Modulos del portal").
- **Texto del título vs. del item**: el título de sección es "Dashboards" (nombre de la tarea). El
  item, al ser por ahora el único, usa un texto más específico -- "Estadisticas de equipo" -- en vez
  de repetir "Dashboards", porque describe mejor lo que muestra `dashboardDesarrollo` y evita
  redundancia visual (título y único item con el mismo texto). Si en el futuro se agregan más
  dashboards, cada uno ya tendría su propio nombre descriptivo bajo el mismo título de sección.
- **Ícono**: ninguno de los archivos de la plantilla (`plantilla.html`/`plantilla.js`/CSS local)
  define el set completo de clases `icon-*` -- son clases de un framework de íconos (tipo Tabler)
  cargado fuera de esta plantilla. La lista de candidatos ya usados en este mismo sidebar es
  `icon-layout-dashboard`, `icon-plus`, `icon-ticket`, `icon-clipboard-list`, `icon-file-text`,
  `icon-book`, `icon-bell`, `icon-receipt-text`, `icon-clock`, `icon-history`, `icon-settings`;
  ninguno encaja mejor que `icon-layout-dashboard` (ya usado por "Panel principal", pero el
  significado -- panel con métricas -- es el mismo concepto). Queda como tarea de implementación
  confirmar contra el set real (buscar el CSS/webfont global que define `.icon-*` antes de
  compilar) si existe una clase más específica (ej. `icon-chart-bar`/`icon-report-analytics`) sin
  inventar una nueva; si no se encuentra evidencia de una mejor, usar `icon-layout-dashboard` como
  fallback razonable.

## Risks / Trade-offs

- [Reusar `icon-layout-dashboard`, ya usado por "Panel principal"] → Mismo ícono en dos items del
  sidebar es aceptable visualmente (quedan en secciones distintas, textos distintos) pero si durante
  la implementación aparece un ícono más específico disponible en el set real, preferirlo.
- [Modificar un template literal grande y ya denso en condicionales] → Mantener el cambio como un
  único bloque `${esAdmin ? ... : ''}` insertado en el punto exacto documentado arriba, sin tocar el
  resto del literal, para minimizar el diff y el riesgo de romper otra sección por error de llaves/
  backticks.
