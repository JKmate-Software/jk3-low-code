## Context

`notifMostrarMensajeVacio()` (`JK3-ADA/Forms/170771189-notificaciones/eventos/170771189-FORM_SCRIPTS.js`,
función ya existente) inserta el bloque `.mensaje-sin-resultados` como hermano de
`.dataTables_scroll`, dentro de `#GRID_NOTIFICACIONES` (`.datagrid.tabla-notificaciones`). El
panel/tabla tiene sus 4 esquinas redondeadas en su estado con contenido; al insertarse este bloque
nuevo, su esquina superior queda recta. El CSS propio del formulario (bloque inyectado por
`FORM_SCRIPTS.js` junto a `.selector-mostrar-grupo`/`.filtros-popover`/`.icono-flecha-notif`) no
define ningún `border-radius` sobre `.mensaje-sin-resultados`, `.tabla-notificaciones` ni
`.contenedor-grid` -- el radio visible en el estado con contenido viene de estilos de Bootstrap/el
tema (p. ej. reglas tipo `:first-child`/`:last-child` sobre el wrapper de la tabla), que no
necesariamente alcanzan a un `<div>` agregado a mano fuera de esa estructura.

Ver proposal.md - Why/What Changes para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Que `.mensaje-sin-resultados` muestre sus 4 esquinas redondeadas con el mismo radio que el resto
  del panel de `GRID_NOTIFICACIONES`, sin tocar texto, ícono ni timing.

**Non-Goals:**
- Generalizar o tocar `mostrarMensajeVacio()` de la plantilla "Portal de Tickets" (ya descartado en
  el change `ba-mejorar-estado-vacio-grilla-notificaciones` -- notificaciones no usa esa plantilla).
- Cualquier otro ajuste visual del módulo de notificaciones no relacionado al borde.

## Decisions

**Decisión final (a pedido explícito del desarrollador, reemplaza la decisión original de abajo):**
en vez de poner el `border-radius` sobre `.mensaje-sin-resultados`, se oculta `.dataTables_scroll`
(el wrapper con el borde/radio del estado con contenido) y se usa el contenedor nativo de la
grilla, `#_GRID_GRID_NOTIFICACIONES` (ya tiene `overflow:hidden`, ver comentario en
`FORM_SCRIPTS.js` junto a `TEMPLATE_FLECHA_GRUPO`), al que se le agrega `border-top: 1px solid #ddd
!important` + `border-radius: 0.5rem` (mismo radio y color de borde que
`.tabla-notificaciones .dataTables_scrollBody`). Ambas reglas quedan acotadas con
`.tabla-notificaciones:has(.mensaje-sin-resultados) ...` -- mismo patrón `:has()` que ya usa
`plantilla.css` (ver regla de `.dataTables_wrapper.dt-bootstrap4:has(.mensaje-sin-resultados)`
más arriba en el archivo) -- y viven en `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css`
(plantilla, no el formulario), junto al bloque ya existente de `.tabla-notificaciones` (igual que
el resto de los estilos propios de esta grilla, movidos ahí "a pedido del desarrollador" según el
comentario vigente en ese archivo).

**Decisión original (descartada por el desarrollador, se deja documentada por contexto):**
aplicar el `border-radius` directamente sobre `.mensaje-sin-resultados` (vía CSS inyectado por el
propio formulario, en el mismo bloque de estilos de `FORM_SCRIPTS.js`), en vez de modificar reglas
genéricas de Bootstrap/tema que afectan el radio del panel en su estado con contenido.

- Alternativa descartada: tocar el radio a nivel del contenedor padre (`#GRID_NOTIFICACIONES` /
  `.contenedor-grid`) con `overflow:hidden` + radio en el padre, para que cualquier hijo quede
  recortado automáticamente. Se descarta porque `.contenedor-grid` es `table-responsive` (necesita
  scroll horizontal) y un `overflow:hidden` ahí puede cortar contenido de la grilla en otros casos
  (ej. dropdowns o tooltips posicionados dentro de una celda) -- cambio de mayor alcance y riesgo
  que el bug puntual reportado.
- Alternativa descartada: depender de que `.mensaje-sin-resultados` sea `:last-child` de algún
  contenedor con radio ya definido por el tema. Es implícito y fragil -- cualquier cambio futuro en
  el orden de hermanos (por ejemplo, agregar un footer) podría romperlo de nuevo sin que sea obvio
  por qué.
- El valor concreto del radio (`border-radius`) SHALL copiarse del que ya usa el panel con
  contenido (inspeccionar el CSS vigente de `.tabla-notificaciones`/`.contenedor-grid`/tema antes de
  fijar el valor en el fix, en vez de inventar un número) para que ambos estados queden visualmente
  idénticos.

## Risks / Trade-offs

- [Riesgo] El radio real del panel puede venir de una clase de Bootstrap/tema que varíe por
  breakpoint o estado (hover, focus) → Mitigación: verificar visualmente con
  `capturar_vista_previa_formulario` tanto el estado "No leídas" como "Todas" sin resultados antes
  de dar el fix por terminado, no asumir un único valor fijo sin comprobarlo.
