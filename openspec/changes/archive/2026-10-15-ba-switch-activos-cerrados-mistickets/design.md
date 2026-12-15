## Context

`abm/misTicketsInterno` ya implementa selección múltiple acumulativa de badges de estado
(`badgeMap`, `estadosFiltroActivos`, `sincronizarClasesBadges()`, `actualizarURLEstadosFiltro()`,
ver `misTicketsInterno/badges-estado-multiseleccion`) y un precedente exacto de filtro fijo
FINALIZADO+CANCELADO (`aplicarFiltroStatCard` sobre `#stat-cerrados-semana`, tarea #6315).

El estilo "seleccionado" de los badges (`.badge-activo`) no vive en el formulario sino en la
Plantilla compartida `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (código `170424`), ya
confirmado como punto único de theming de badges/stat-cards para los `abm/` que la consumen
(`shared/centralizacion-estilos-badges-stat-cards`, changes archivados
`2026-10-01-ba-badges-multiseleccion-misticketsinterno`, `2026-10-01-ba-sync-badges-mistareas`,
`2026-10-06-ba-centralizar-colores-badges-stat-cards`). `.badge-activo` solo se aplica hoy vía el
handler de click sobre `.badge-filtro` en `plantilla.js` (líneas ~911-922) y vía
`sincronizarClasesBadges()` del formulario — no se usa para ningún otro tipo de badge
(estado/prioridad por color), confirmado revisando `eventos/` de `misTicketsInterno`.

Confirmado con el desarrollador (BAUTISTAR): el cambio de ícono x + círculo debe hacerse
directamente en la Plantilla compartida, no como override acotado a `misTicketsInterno` — se acepta
y se busca que se propague a los demás formularios que ya usan `.badge-filtro`/`.badge-activo`
(`abm/misTickets`, `abm/misTareas`). Ver proposal.md - Impact.

## Goals / Non-Goals

**Goals:**
- Reusar al máximo la lógica ya existente del formulario (`estadosFiltroActivos`,
  `actualizarURLEstadosFiltro`, `sincronizarClasesBadges`, `aplicarFiltroStatCard`) en vez de crear
  un mecanismo de filtrado paralelo para el switch.
- El ícono x + círculo queda acotado por selector CSS a `.badge-filtro.badge-activo`, no a
  `.badge-activo` en general, para no afectar ningún otro uso futuro o existente de esa clase fuera
  del contexto de filtro.

**Non-Goals:**
- No se migra `misTicketsInterno` ni otros formularios al mecanismo `badge(tipo, valor)`/
  `statCard(...)` de `shared/centralizacion-estilos-badges-stat-cards` — el switch y el ícono de
  selección son ortogonales a ese mapeo de color por estado/prioridad.
- No se replica el control switch en sí (`abm/misTareas`, `abm/misTickets`) — solo el estilo visual
  de `.badge-filtro.badge-activo`, que es compartido por construcción al vivir en la Plantilla.
- No se cambia el contrato del webservice/procedure de listado (`PROC_GET_TICKETS_ADMIN_PORTAL`):
  el filtrado sigue siendo client-side.

## Decisions

**Nota:** el diseño original de esta sección (switch "Activos/Cerrados" con labels de texto,
sincronizado 1:1 con `{FINALIZADO, CANCELADO}`) se reemplazó durante la implementación a pedido
explícito del desarrollador, tras revisión visual en vivo del control ya creado. Las decisiones
de abajo documentan el diseño FINAL, no el original — ver proposal.md (What Changes) para el motivo
de cada ajuste.

1. **Switch "Todos/Ninguno" + botón "Cancelado/Finalizado" como 2 controles nuevos separados**,
   ambos dentro de `CONTROL_FORM_17042223`, con `ORDEN` fijado en la misma llamada a `crear_control`
   para quedar en orden `badge-finalizados(9) → switch(10, ms-auto) → botón(11) → BTN_LIMPIAR(12,
   perdió su ms-auto)`:
   - **Switch** (`HTMLBOX` — único tipo que acepta markup/CSS libre vía `TEXTO`): reutiliza el
     track/thumb `.theme-switch`/`.theme-switch-thumb` ya existente en `plantilla.css` (toggle de
     tema claro/oscuro), pero con un estado propio (`#switch-todo-ninguno.activo`) — nunca
     `body.dark-mode`, que es el estado del tema global. Dentro del thumb de 22px van 2 íconos
     (`icon-check`/`icon-x`, clases del sistema global de íconos ya usadas en este formulario —
     `icon-calendar`, `icon-ellipsis`, `icon-rotate-ccw`) con crossfade de opacidad, sin texto (el
     texto "Activos"/"Cerrados" no entraba legible en un círculo de ese tamaño, y además dejó de
     tener sentido semántico una vez que el switch pasó a ser "marcar todos/ninguno" en vez de
     "activos/cerrados").
   - **Botón** (`BUTTON` estándar): `CLASE: btn-secondary` igual que `BTN_LIMPIAR`, pasa a
     `btn-primary` cuando el filtro vigente es exactamente `{FINALIZADO, CANCELADO}`.
2. **Switch = marcar/desmarcar TODOS los 8 badges de ESTADO + "Presupuesto pendiente" de un saque**
   (no ya un alias de `{FINALIZADO, CANCELADO}, que pasó al botón nuevo): `icon-check` visible =
   `estadosFiltroActivos` tiene los 8 estados Y `presupuestoPendienteActivo === true`; `icon-x`
   visible en cualquier otro caso (incluido "ninguno" y cualquier estado intermedio/mixto — sin un
   tercer ícono para "mixto", confirmado con el desarrollador).
3. **"Presupuesto pendiente" tratado como uno más de los badges por defecto**, no como una
   dimensión 100% independiente (ajuste pedido explícitamente tras la primera revisión visual): el
   switch y el botón "Cancelado/Finalizado" también lo marcan/desmarcan como parte de su efecto
   (`aplicarFiltroSwitchTodoNinguno`/`aplicarFiltroCanceladoFinalizado` tocan
   `presupuestoPendienteActivo` además de `estadosFiltroActivos`), y el contador de
   `obtenerCantidadFiltrosActivos()` lo suma con el mismo criterio que los badges de estado (+1 si
   está activo).
4. **"Presupuesto pendiente" vive DENTRO del parámetro `filtro`** (token reservado
   `PRESUPUESTO_PENDIENTE`, nunca en un parámetro `presuPendiente` separado como en el diseño
   original): bug encontrado durante la implementación — un link externo con un `filtro` puntual
   (ej. la stat-card "Finalizados" de `abm/dashboardTicketsInterno`, que navega a
   `misTicketsInterno?filtro=FINALIZADO`) reemplazaba los 8 badges de ESTADO pero dejaba
   "Presupuesto pendiente" en su default (activo), arrastrándolo de yapa sin que el link lo pidiera.
   Unificar ambas dimensiones en el mismo parámetro hace que un `filtro` explícito reemplace
   siempre las dos a la vez, consistente con cómo ya se comporta para los 8 badges de ESTADO.
   `tokensFiltroActual()` arma la lista combinada (fuente única reusada por
   `actualizarURLEstadosFiltro()` y `sincronizarURLFiltrosDimension()`, antes duplicada).
5. **Contador de "Limpiar filtros" por conteo directo, no por diferencia contra el default**:
   `obtenerCantidadFiltrosActivos()` suma 1 por cada badge de ESTADO activo (y por "Presupuesto
   pendiente" si está activo), sin importar si coincide con `ESTADOS_BADGE_DEFAULT` — reemplaza
   `contarBadgesDistintosDelDefault()` (que contaba solo desviaciones). Con el switch Todos/Ninguno
   y el botón Cancelado/Finalizado ya en el formulario, contar solo diferencias quedaba confuso:
   por defecto mostraba 0 pese a tener 7 badges marcados (6 de estado + presupuesto pendiente).
6. **`sincronizarEstadoSwitchTodoNinguno()`/`sincronizarEstadoBotonCanceladoFinalizado()` como
   funciones idempotentes de solo-lectura de estado** (ambas agrupadas bajo
   `sincronizarWidgetsFiltroEstado()`): derivan siempre su estado visual de
   `estadosFiltroActivos`/`presupuestoPendienteActivo` vigentes, nunca un booleano propio
   desincronizable — mismo patrón que `sincronizarClasesBadges()`. Se llaman desde: la
   inicialización del script, el evento del switch/botón mismos, el click handler de cada badge
   individual (incluido "Presupuesto pendiente"), y el tail común de `aplicarFiltroStatCard` (cubre
   `#stat-cerrados-semana` y cualquier otra stat-card, de forma genérica).
7. **Manipulación DOM vía jQuery** (`$('#id').addClass/removeClass/toggleClass`), nunca
   `document.getElementById`/`querySelector`, siguiendo la convención de estilo del IDE JK3.
8. **Binding de click del switch/botón vía jQuery directo en `FORM_SCRIPTS.js`**
   (`$('#switch-todo-ninguno').on('click', ...)`), NO vía `crear_evento_control`: el switch vive
   dentro del `TEXTO` de un `HTMLBOX`, no es un control con eventos de plataforma propios — bindear
   `crear_evento_control` al HTMLBOX dispararía con cualquier click dentro de esa caja, no solo
   sobre el switch. Mismo patrón ya usado en este archivo para las stat-cards clickeables.
9. **Ícono x + círculo acotado a `.badge-filtro.badge-activo`** en `plantilla.css`, vía un único
   pseudo-elemento `::before` con `background-image` de un SVG inline (data URI) ya coloreado por
   estado (gris para el texto normal no aplica más — el ícono solo existe en el estado activo), en
   vez de `mask-image`/`currentColor`: esa variante se probó primero y se descartó porque un
   `::after` duplicado quedaba al final del texto en vez de al principio, y un `::before`
   posicionado en absoluto se superponía al texto (ver tasks.md 1.2 para el detalle). Tamaños en
   `em` (no `px`) con `display: inline-flex` en el badge activo, para que el círculo escale con el
   font-size del badge y no quede más grande que el resto — ajustado tras 2 rondas de revisión
   visual. **Ajustado también el alcance**: la redacción original pedía el ícono x en TODO
   `.badge-filtro` (activo o no); el desarrollador pidió acotarlo solo al activo tras ver el
   resultado (ver spec de `shared/icono-circulo-badge-filtro-activo`, actualizada para reflejarlo).

## Risks / Trade-offs

- [Cambiar `plantilla.css` compartida afecta visualmente `abm/misTickets` y `abm/misTareas` sin que
  esta tarea cubra su validación funcional] → Mitigación: el cambio es puramente de estilo del
  estado ya seleccionado (no cambia lógica de filtrado en esos formularios); validar visualmente
  con `compilar_y_previsualizar`/captura en al menos uno de esos formularios además de
  `misTicketsInterno`.
- [Confundir la fuente de verdad del estado del switch/botón con un estado propio desincronizable]
  → Mitigación: `sincronizarEstadoSwitchTodoNinguno()`/`sincronizarEstadoBotonCanceladoFinalizado()`
  derivan siempre de `estadosFiltroActivos`/`presupuestoPendienteActivo` vigentes, nunca se guarda
  un booleano "switch/botón activado" independiente.
- [El VFS que proyecta `form.html`/`form.json` puede quedar desactualizado tras un
  `compilar_y_previsualizar` exitoso, haciendo parecer que un cambio de estructura no se aplicó] →
  Mitigación: verificar con `obtener_estado_formulario` (lectura directa, no el archivo) cuando la
  lectura del archivo no coincida con lo esperado tras compilar.
