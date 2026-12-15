## Context

`crearListadoTiposReclamosMenu()` (plantilla.js del Portal de Tickets, líneas ~230-282) arma el
sidebar completo vía template strings inyectados con jQuery (`lastItem.before(...)`), condicionado
hoy solo por `const esAdmin = _usuario.DE_CREAR === 1;` (línea 222). Se invoca una sola vez por
carga de página, en `$(document).ready(...)` (línea 400) -- la plantilla no es SPA, se re-ejecuta
completa en cada navegación. El campo `_usuario.PROPIO` no se usa en ningún lugar de este archivo
hoy; ver proposal.md - Why para la motivación del cambio.

Rutas reales confirmadas en el código actual (esAdmin=true):
- "Panel principal" → `/abm/dashboardTicketsInterno`
- "Nuevo ticket" → `/abm/emisionreclamo?codCatMensaje=1003`
- "Mis tickets" → `/abm/misTicketsInterno[?responsable=...]`
- "Mi agenda" → `/abm/agendaEventoTickets`
- "Mis Tareas" → `/abm/misTareas`
- "Guias y ayuda" / "Novedades" → `http://telemedicina.jakemate.net:19080/abm/helpDesk`
  (`target="_blank"`, **host y puerto distintos** del portal, no es una ruta propia de esta app)
- "Factura proveedor" → `/abm/facturaproveedor` (`target="_blank"`)
- "Dashboards" → `/abm/dashboardDesarrollo`
- "Administración" → `/abm/clientes`, `/abm/usuarios` (`target="_blank"`)

## Goals / Non-Goals

**Goals:**
- Reducir el sidebar a 3 ítems ("Mi agenda", "Mis Tareas", "Guías y ayuda") cuando
  `esAdmin && _usuario.PROPIO === 0`, sin tocar el comportamiento para cualquier otro caso.
- Agregar un guard de ruta que redirija a `/abm/agendaEventoTickets` cuando ese mismo usuario
  carga una página del portal cuya ruta no es una de las permitidas.

**Non-Goals:**
- No se valida nada a nivel backend/webservice (ver proposal.md - Fuera de alcance).
- No se cubre el caso de "Guías y ayuda" para el guard de redirección: es un link externo
  (`target="_blank"`, otro host) que el propio navegador abre en pestaña nueva -- nunca cambia el
  `pathname` de la pestaña del portal, así que no participa del chequeo de ruta actual.

## Decisions

**Decisión 1 -- Variable única `propioLimitado`.**
Se agrega `const propioLimitado = esAdmin && _usuario.PROPIO === 0;` junto a la declaración de
`esAdmin` (línea 222), y se usa esa variable (no repetir `_usuario.PROPIO === 0` en cada punto) para
condicionar tanto el bloque reducido del sidebar como el guard de navegación. Alternativa
descartada: evaluar `_usuario.PROPIO` de forma inline en cada `${...}` del template -- se descarta
porque ya hay precedente de una sola condición reusada (`esAdmin`) y evita repetir la misma
expresión booleana cuatro o cinco veces.

**Decisión 2 -- Bifurcar el template en `crearListadoTiposReclamosMenu()` con un bloque temprano.**
Cuando `propioLimitado` es `true`, la función retorna un template reducido (solo los 3 ítems,
sin secciones "Dashboards"/"Administración"/resto de "Modulos del portal") en vez de reusar el
template completo con más `${condición ? ... : ''}` anidados. Alternativa descartada: agregar
`propioLimitado` como condición extra dentro de cada `${esAdmin ? ... : ''}` existente -- se
descarta porque varios ítems hoy no están condicionados por nada (`'Panel principal'`, `'Nuevo
ticket'`, `'Mis tickets'`), habría que agregarles condición nueva a cada uno, con más riesgo de
dejar alguno sin cubrir que escribir un bloque separado y corto para el caso reducido.

**Decisión 3 -- Guard de ruta por lista explícita de prefijos permitidos, ejecutado dentro de
`crearListadoTiposReclamosMenu()` antes de inyectar el HTML.**
Lista cerrada: `['/abm/agendaEventoTickets', '/abm/misTareas']` (el helpDesk no aplica, ver
Non-Goals). Si `propioLimitado` es `true` y `window.location.pathname` no empieza con ninguno de
esos prefijos, se hace `location.href = '/abm/agendaEventoTickets'` y se corta la ejecución del
resto de la función (no tiene sentido seguir armando el sidebar de una página de la que el
usuario va a ser sacado). Alternativa descartada: un guard centralizado a nivel de backend/ruteo
-- fuera de alcance (ver proposal.md - Fuera de alcance, es navegación/UI, no autorización de
datos a nivel de API).

**Decisión 4 -- No tocar `marcarNavItemActivo()`, `inicializarTooltipsSidebar()` ni
`calcularYAplicarAnchoSidebar()`.**
Las tres ya operan sobre el DOM resultante de `#sidebar-nav` sin asumir qué ítems existen (iteran
con `.each()` sobre lo que haya), así que funcionan igual con el sidebar de 3 ítems sin cambios de
código -- confirmado leyendo su implementación (líneas 209-220 y 284-337).

## Risks / Trade-offs

- [Un futuro ítem nuevo del sidebar queda afuera de la lista de 3 permitidos sin que quien lo
  agregue lo note] → el bloque reducido vive en el mismo archivo/función que el sidebar completo,
  a pocas líneas de distancia, y el spec `restriccion-navegacion-propio` deja explícito el listado
  cerrado de 3 ítems -- revisar ese spec al tocar el sidebar es la mitigación, no hay enforcement
  automático posible dentro de esta plantilla.
- [El guard corta con `location.href`, lo que dispara una recarga completa de página] → es el
  mismo mecanismo que ya usa `DATOSLOGIN()` (línea 193/205) para redirigir por sesión inválida;
  consistente con el patrón existente de esta plantilla, no es una técnica nueva.
