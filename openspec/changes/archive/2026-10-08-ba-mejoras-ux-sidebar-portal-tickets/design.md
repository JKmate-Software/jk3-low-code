## Context

El sidebar (`#sidebar-nav`) se arma en `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`
(función en torno a la línea 178), compartida por todas las páginas del Portal de Tickets
(dashboards, mis tickets, administración, etc. — ver `openspec/specs/portal_de_tickets/`). Hoy
tiene ancho fijo y colapsa ocultando el texto de golpe. Ver `proposal.md` - Why para la
motivación completa.

Restricciones del repo que aplican a este cambio (`jk3-javascript-conventions`): el DOM se
manipula exclusivamente con jQuery (prohibido `document.getElementById`/`querySelector`),
prohibido cargar librerías/CDN externos, variables `let`/`var` (nunca implícitas), límite de 120
columnas por línea, y código reemplazado se comenta con fecha + autor en vez de borrarse.

## Goals / Non-Goals

**Goals:**
- Tooltips, ancho dinámico y transición animada implementados solo con jQuery + CSS, sin
  dependencias nuevas.
- El cálculo de ancho debe seguir siendo válido si cambia el conjunto de opciones visibles (por
  rol) o se agregan ítems nuevos al menú en el futuro.

**Non-Goals:**
- No se rediseña la estructura de datos de las opciones del menú ni su lógica de
  visibilidad por rol (`esAdmin`).
- No se toca el comportamiento del sidebar en mobile.

## Decisions

- **Tooltips**: usar el tooltip de Bootstrap (`$(...).tooltip()`) ya cargado por la plantilla
  (ver otras pantallas del Portal que ya lo usan), inicializándolo sobre cada ítem de
  `#sidebar-nav` con `title` = nombre de la sección y `data-placement="right"`, habilitado solo
  cuando el sidebar está en modo reducido (se destruye/deshabilita el tooltip al expandir, para
  no duplicar la información ya visible como texto). Alternativa descartada: tooltip custom con
  `<div>` propio — más código y más superficie de bugs de posicionamiento sin necesidad, dado que
  Bootstrap ya está disponible.
- **Ancho dinámico**: calcular el ancho máximo necesario midiendo el `scrollWidth` real de cada
  `.sidebar-titulo`/ítem de menú ya renderizado en el DOM (con jQuery, iterando
  `$('#sidebar-nav .sidebar-titulo, #sidebar-nav a')` y tomando el máximo), en vez de medir texto
  con `canvas.measureText()`. Alternativa descartada: medir con `canvas.measureText()` — requiere
  mantener a mano la misma fuente/tamaño que el CSS real y se desincroniza si cambia el estilo;
  medir el elemento ya renderizado evita esa duplicación y automáticamente queda correcto ante
  ítems nuevos o cambios de rol, cumpliendo el requisito de no hardcodear el ancho.
- **Padding**: sumar un valor fijo en píxeles (a definir en la tarea de implementación, ej.
  `+32px`) sobre el ancho medido, como constante nombrada (no mágica) en el JS de la plantilla.
- **Transición**: usar transición CSS (`transition: width, opacity`) sobre las clases ya
  existentes de expandido/colapsado, en vez de animar con jQuery (`.animate()`) — más performante
  (compositor del navegador) y consistente con el resto de animaciones de la plantilla.

## Risks / Trade-offs

- [Medir `scrollWidth` requiere que el ítem ya esté en el DOM con su texto final] → calcular el
  ancho después del render inicial del menú (ya sea en el mismo punto donde hoy se arma
  `#sidebar-nav`, o en un recálculo posterior si el conjunto de ítems cambia dinámicamente por
  rol), nunca antes de que el contenido esté pintado.
- [Deshabilitar/recrear el tooltip de Bootstrap al expandir/colapsar en cada toggle podría
  introducir un costo de performance perceptible si se hace sobre todos los ítems en cada click]
  → inicializar los tooltips una sola vez al cargar el sidebar y solo togglear su atributo
  `enable`/`disable` (API de Bootstrap tooltip), no destruir/recrear la instancia.
