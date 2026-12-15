## Context

Ver `proposal.md` - Why. El mecanismo de bloqueo de scroll y la regla de z-index viven en dos
archivos de la plantilla compartida "Portal de Tickets" (`COD_PLANTILLA_JK3 = 170424`):

- `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css`:
  - Línea ~3055-3059: `.dataTables_scrollHead, .datagrid thead { position: relative; z-index:
    100001; }` (a eliminar).
  - Línea ~3078-3081: `.spinner-carga-bloqueando-scroll.spinner-carga-bloqueando-scroll.spinner-carga-bloqueando-scroll.spinner-carga-bloqueando-scroll
    { overflow-x: hidden !important; cursor: default !important; }` (a eliminar, junto con su
    comentario explicativo).
- `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`:
  - `mostrarSpinnerCarga`: `addClass("spinner-carga-bloqueando-scroll")` sobre
    `.dataTables_wrapper.dt-bootstrap4 > .row:nth-child(2), .dataTables_scrollBody` cuando el
    contenedor es una grilla.
  - `ocultarSpinnerCarga`: `removeClass("spinner-carga-bloqueando-scroll")` simétrico.
  - Handler `$(document).on('mousedown', '.dataTables_wrapper', ...)`: primera línea
    `if ($(this).find('.spinner-carga-bloqueando-scroll').length) return;` que aborta el
    drag-to-scroll manual mientras el overlay está activo.

Las cuatro piezas están acopladas: la clase CSS bloquea scroll nativo (rueda/touch vía
`overflow-x:hidden`), y el guard del `mousedown` bloquea el drag manual (que mueve `scrollLeft`
por JS, ajeno a `overflow-x`). Para permitir scroll real hay que sacar las dos vías a la vez; sacar
solo una deja la otra bloqueando igual.

El bloque de z-index 100001 es independiente de lo anterior: solo resuelve que el header de la
grilla (`.dataTables_scrollHead`/`.datagrid thead`) quede por encima del overlay
(`#spinner-grilla`, z-index 100000) durante la carga.

## Goals / Non-Goals

**Goals:**
- Permitir scroll vertical, horizontal y drag manual de una grilla mientras su overlay "caballo"
  está visible.
- Eliminar el bloque CSS de z-index 100001 sobre `.dataTables_scrollHead`/`.datagrid thead`.
- Preservar el resto del comportamiento del overlay compartido (ver spec no modificada:
  posicionamiento, blur, múltiples instancias) sin tocarlo.

**Non-Goals:**
- Rediseñar el loader "caballo" en sí (estética/animación) — fuera de alcance (ver proposal.md).
- Tocar el JS de evento de ningún formulario individual — el fix es íntegramente en la plantilla
  compartida.
- Introducir un mecanismo nuevo de apilamiento (z-index) para el header — el pedido es eliminar el
  existente, no reemplazarlo por otro.

## Decisions

**Decisión 1 — Comentar, no borrar.** La convención del repo (`jk3-javascript-conventions`) es no
borrar código sino comentarlo con fecha + desarrollador cuando deja de usarse. Dado que acá se
trata de un bloque auto-contenido (una regla CSS completa, dos líneas de `addClass`/`removeClass`,
y un guard de una línea) cuyo propósito ya no aplica y que no se prevé reactivar, se sigue esa
convención comentando los cuatro puntos en vez de eliminar las líneas, con un comentario que cite
esta tarea (`// Tarea JKmate #6312 (2026-10-13, BAUTISTAR): bloqueo de scroll ya no corresponde,
ver change ba-fix-grid-loading-scroll-zindex`). Se evaluó borrar directamente (más limpio, menos
ruido visual) pero se descartó por ser una convención explícita del repo, no una preferencia de
estilo discrecional.

**Decisión 2 — El bloque de z-index 100001 sí se elimina, no se comenta.** A diferencia de la
Decisión 1, la tarea pide explícitamente "eliminar" ese bloque como criterio de aceptación
puntual, y es una regla de una sola declaración sin lógica JS acoplada — se borra directamente
(dejando opcionalmente un comentario de una línea con la referencia a la tarea, sin mantener el
código muerto). Mismo tratamiento para su comentario explicativo asociado (líneas ~3048-3054).

## Risks / Trade-offs

- **[Riesgo] Quitar el z-index 100001 puede destapar el header de la grilla detrás del overlay en
  algún caso no cubierto por las pruebas visuales de `20261008-ba-tickets-loading-component-performance`**
  (el change que originalmente introdujo la regla, ver su `tasks.md` sección 1.2) → Mitigación:
  verificación visual manual explícita (no solo Playwright, que no valida bien layout/z-index) en
  al menos una grilla antes y después de inicializar el scroll de DataTables (los dos momentos que
  motivaron originalmente extender el selector a `.datagrid thead`), pidiendo confirmación del
  desarrollador antes de cerrar la tarea — mismo criterio que la tarea 7.2 de ese change anterior.
- **[Riesgo] Permitir el drag manual mientras la grilla está cargando puede generar una
  sensación visual rara si el usuario arrastra justo cuando llegan datos nuevos y DataTables
  repinta** → Mitigación: no hay guard adicional que agregar sin reintroducir el bloqueo que la
  tarea pide remover; se acepta el trade-off tal cual lo pidió el desarrollador (la tarea no pide
  ningún comportamiento intermedio).
- **[Riesgo] Plantilla compartida por múltiples formularios** → un bug introducido acá se
  propaga a todos los que usan el overlay "caballo" sobre una grilla → Mitigación: verificar
  visualmente en más de un formulario de los listados en `proposal.md` - Impact antes de cerrar.

## Open Questions

(ninguna — el alcance y el criterio de aceptación de la tarea #6312 ya resuelven las decisiones de
diseño relevantes)
