**Tarea JKmate:** #6318 (BAUTISTAR) — Switch "Activos/Cerrados" junto a badge Finalizados + estilo seleccionado con icono x (misTicketsInterno)

## Why

En `abm/misTicketsInterno` no hay forma rápida de ver solo los tickets cerrados (FINALIZADO +
CANCELADO) sin tocar manualmente dos badges de estado. Además, el estado "seleccionado" de los
badges de filtro (`.badge-filtro.badge-activo`) hoy solo se distingue por color de texto/fondo, sin
un ícono que refuerce visualmente cuáles filtros están activos — inconsistente con el resto del
sistema, donde los íconos ya se resuelven con lucide.

## What Changes

**Rediseñado durante la implementación, a pedido explícito del desarrollador (BAUTISTAR), tras
revisión visual en vivo — ver design.md para el detalle de cada ajuste:**

- Nuevo control switch "Todos/Ninguno" (solo íconos check/x, sin texto) en `abm/misTicketsInterno`,
  pegado al badge "Finalizados" con `ms-auto`, que marca/desmarca de un saque los 8 badges de
  ESTADO **más** "Presupuesto pendiente" (tratado como uno más de los badges por defecto, no como
  una dimensión aparte) — sin tocar `fechaDesde`/`fechaHasta`.
- Nuevo botón "Cancelado/Finalizado" (estilo `btn-secondary`, igual que "Limpiar"; pasa a
  `btn-primary` cuando está activo), ubicado entre el switch y "Limpiar", que fija el filtro al set
  `{FINALIZADO, CANCELADO}` (desmarcando "Presupuesto pendiente") y, tocado de nuevo, revierte al
  set por defecto (`ESTADOS_BADGE_DEFAULT` + "Presupuesto pendiente" activo) — mismo patrón que
  `aplicarFiltroStatCard`.
- Ambos widgets se mantienen sincronizados en ambos sentidos con: la URL (`filtro`), los badges
  individuales (incluido "Presupuesto pendiente") y el click en la stat-card existente
  `#stat-cerrados-semana`.
- "Presupuesto pendiente" se unifica con `estadosFiltroActivos` en la URL: vive dentro del mismo
  parámetro `filtro` (token reservado `PRESUPUESTO_PENDIENTE`), ya no en un parámetro
  `presuPendiente` separado — así un link externo con un `filtro` puntual (ej. la stat-card
  "Finalizados" de `abm/dashboardTicketsInterno`, que navega a `misTicketsInterno?filtro=FINALIZADO`)
  reemplaza también esta dimensión en vez de arrastrarla de yapa (bug reportado durante la
  implementación).
- El contador de "Limpiar filtros" (`BTN_LIMPIAR`) ahora suma cada badge de ESTADO activo (y
  "Presupuesto pendiente" si está activo) sin importar si coincide con el default, en vez de solo
  las diferencias contra él — con el switch Todos/Ninguno, contar solo diferencias quedaba confuso
  (mostraba 0 con 7 badges marcados).
- Unificación visual de los badges de filtro (`.badge-filtro`) **activos** en la plantilla compartida
  `Portal de Tickets`: cuando un badge está activo (`.badge-filtro.badge-activo`) muestra un ícono
  "x" dentro de un círculo con fondo blanco, borde igual al borde actual del badge activo, e ícono
  del mismo azul que el texto activo (tamaños en `em`, para no quedar más grande que el resto de los
  badges). El badge no activo no lleva ícono (mantiene su estilo previo — ajustado tras revisión
  visual: la redacción original pedía el ícono en todo badge, activo o no). Este cambio vive en la
  plantilla compartida, no en el formulario puntual, y por lo tanto se refleja también en cualquier
  otro `abm/` que use `.badge-filtro` para filtrar (confirmado con el desarrollador: es la intención,
  no un efecto colateral a evitar).

## Capabilities

### New Capabilities
- `misTicketsInterno/switch-activos-cerrados`: switch "Todos/Ninguno" + botón "Cancelado/Finalizado"
  sincronizados con badges (incluido "Presupuesto pendiente"), URL unificada (`filtro`) y stat-card
  "Cerrados" en `abm/misTicketsInterno`; contador de "Limpiar filtros" por conteo directo de badges
  activos.
- `shared/icono-circulo-badge-filtro-activo`: estilo visual (círculo blanco/borde azul + ícono x)
  para `.badge-filtro.badge-activo` en la Plantilla `Portal de Tickets`, consumida por todos los
  formularios `abm/` que filtran con badges.

### Modified Capabilities
(ninguna — no cambia el comportamiento ya cubierto por `misTicketsInterno/badges-estado-multiseleccion`
ni por `shared/centralizacion-estilos-badges-stat-cards`: la selección múltiple acumulativa de
badges y el mecanismo `badge(tipo, valor)`/`statCard(...)` de color por estado/prioridad quedan
intactos; el ícono x + círculo es un estado de selección ortogonal a ese color.)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421179-misTicketsInterno/` (`abm/misTicketsInterno`): 2 controles nuevos
    dentro de `CONTROL_FORM_17042223` (`17042223`) — `HTMLBOX` `SWITCH_TODO_NINGUNO` (`170772585`,
    `ORDEN 10`, `ms-auto`) y `BUTTON` `BTN_CANCELADO_FINALIZADO` (`170772586`, `ORDEN 11`) —
    ubicados entre `BADGE - #badge-finalizados` (`17042325`, `ORDEN 9`) y `BUTTON - #BTN_LIMPIAR`
    (`17042224`, `ORDEN 12`, perdió su `ms-auto` original). Lógica de click vía jQuery directo en
    `eventos/170421179-FORM_SCRIPTS.js` (mismo patrón ya usado ahí para las stat-cards), no vía
    `crear_evento_control` (el switch vive dentro del `TEXTO` de un `HTMLBOX`, no es un control con
    eventos de plataforma propios). Edición directa de `eventos/170421179-FORM_SCRIPTS.js` (lógica
    ya existente reusada: `badgeMap`, `estadosFiltroActivos`, `ESTADOS_BADGE_DEFAULT`,
    `actualizarURLEstadosFiltro()`, `sincronizarClasesBadges()`, `aplicarFiltroStatCard()`,
    `obtenerCantidadFiltrosActivos()`).
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (código `170424`, compartida): nueva regla
    acotada a `.badge-filtro.badge-activo` (círculo + ícono x, vía `background-image` con SVG
    inline, sin tocar `.badge-activo` fuera de ese selector compuesto ni ningún otro badge). Impacta
    visualmente a todo formulario `abm/` que ya consume esta Plantilla y usa `.badge-filtro` para
    seleccionar estado (al menos `abm/misTickets`, `abm/misTareas`, `abm/misTicketsInterno`, según
    los changes archivados `2026-10-01-ba-badges-multiseleccion-misticketsinterno`,
    `2026-10-01-ba-sync-badges-mistareas` y `2026-10-06-ba-centralizar-colores-badges-stat-cards`).
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`: sin cambios (el ícono se resuelve
    enteramente en CSS, sin requerir ningún `<span>`/`<i>` nuevo en el markup de los badges).
- **Tools MCP**: `crear_control` (switch + botón nuevos), `modificar_control` (reordenar/reestilar
  `BTN_LIMPIAR`, ajustes del switch/botón), `compilar_y_previsualizar` obligatorio tras cualquier
  tanda de cambios estructurales. Nota de entorno: durante la implementación se observó que
  `form.html`/`form.json` proyectados por el VFS pueden quedar desactualizados pese a un
  `compilar_y_previsualizar` exitoso — `obtener_estado_formulario` sí refleja el estado real; ver
  feedback reportado aparte.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna (ícono "x"/"check" vía SVG inline embebido en CSS/markup propio;
  sin webservice/browser/reporte nuevo).
