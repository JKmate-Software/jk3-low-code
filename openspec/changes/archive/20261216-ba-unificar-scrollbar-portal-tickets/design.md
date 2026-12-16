## Context

El bloque de scrollbar personalizada vive hoy embebido en el `TEXTO` del control HTMLBOX
`CONTROL_FORM_1704234` de `detalleTicketInterno`, con el selector `::-webkit-scrollbar` sin scopear
(ver proposal.md - Why). La plantilla "Portal de Tickets" (`JK3-ADA/Plantillas/Portal de
Tickets/plantilla.css`) ya tiene otros estilos de scroll puntuales scopeados a selectores de ID
(`#resultados-search-procesos-abm.dropdown-menu::-webkit-scrollbar`) y el manejo de scroll vertical
del layout general (`html, body { overflow: hidden }`, `.contenido { overflow-y: auto }`,
ver comentarios `ba-scrollbar-vertical-topbar-portal` en el archivo), que esta migración no toca.

## Goals / Non-Goals

**Goals:**
- Una sola definición en `plantilla.css` para el estilo de scrollbar personalizada, reutilizable por
  cualquier formulario de la plantilla "Portal de Tickets" vía la clase `.scroll-personalizado`.
- No introducir una regla global que cambie el aspecto de scrollbars que hoy no la piden.

**Non-Goals:**
- No se toca el comportamiento de scroll del layout general (`.contenido`, `html`/`body`).
- No se tocan las reglas de `.contenedor-texto-mensaje` del mismo control (recorte/expansión de texto
  de mensajes), que no son parte del estilo de scrollbar.
- No se audita ni se migra ningún otro formulario que pudiera tener un `<style>` de scrollbar propio
  fuera del alcance de la tarea (`detalleTicketInterno` es el único caso detectado y mencionado en la
  tarea).

## Decisions

- **`*::-webkit-scrollbar` global con `!important`, no scopeado a `.scroll-personalizado`**: la
  primera versión scopeaba a `.scroll-personalizado` (incluso extendida a `.scroll-personalizado *`
  para alcanzar al descendiente real con overflow, ver "Riesgo materializado" abajo), pero en el
  navegador seguía mostrando la scrollbar nativa en `#ticket-card`/`#contenedor-mensajes` incluso
  después de recompilar y descartar caché del navegador y de Firefox como causa. Sin un diagnóstico
  concluyente de por qué el selector scopeado no tomaba efecto, el desarrollador pidió ir directo a
  global + `!important` en vez de seguir investigando la causa puntual. Afecta todos los scrollbars
  de la plantilla "Portal de Tickets" (no solo `.scroll-personalizado`) — revierte la decisión
  original de esta sección, que descartaba lo global para no tocar otras scrollbars nativas
  (grillas, dropdowns, `.contenido`); el desarrollador confirmó que ese alcance más amplio es
  aceptable. Confirmado con el desarrollador (ambas decisiones, la original y el cambio posterior).
- **Eliminar el `<style>` de scrollbar del control, no duplicarlo**: una vez que la regla vive en
  `plantilla.css`, mantenerla también en el control sería redundante y una futura edición de uno de los
  dos lugares quedaría desincronizada sin que nada lo avise. Alternativa descartada: dejarlo duplicado
  "por las dudas" — se descartó porque no hay necesidad real (la plantilla ya cubre el caso) y genera
  deuda de mantenimiento. Confirmado con el desarrollador.
- **Edición directa de `plantilla.css`, no una tool MCP**: `JK3-ADA/Plantillas/<nombre>/` es un recurso
  de plantilla checkouteado en disco (mismo esquema que formularios/reportes vía VCS), no un
  `form.json`/`form.html` regenerado en compilación — el archivo CSS es editable directamente.

## Risks / Trade-offs

- [El contenedor de `detalleTicketInterno` podría depender de algún detalle de especificidad CSS del
  `<style>` inline (que se renderiza dentro del propio HTMLBOX) distinto al de `plantilla.css` (hoja
  global de la plantilla)] → Mitigación: verificar visualmente con
  `capturar_vista_previa_formulario`/`abrir_vista_previa_formulario` después de aplicar ambos cambios,
  antes de dar la tarea por terminada.
  **Riesgo materializado, primer intento de solución y solución final**: el elemento que lleva
  `.scroll-personalizado` (`#ticket-card`) no es el que realmente scrollea — su hijo
  `#contenedor-mensajes` (con `style="overflow-y: auto"` inline) es el que tiene el overflow real.
  El `<style>` inline viejo "funcionaba" porque su `::-webkit-scrollbar` era global (sin scope) y
  alcanzaba a cualquier scrollbar de la página. Al scopear a `.scroll-personalizado`, la regla dejó
  de alcanzar al verdadero contenedor con scroll, y éste volvía a mostrar la scrollbar nativa del
  navegador (confirmado con Claude in Chrome: `getComputedStyle(contenedor-mensajes,
  '::-webkit-scrollbar')` daba `width: auto` en vez de `10px`). Primer intento: extender cada regla
  a `.scroll-personalizado *` además del propio elemento con la clase, para cubrir el caso de un
  descendiente con el overflow real. En una verificación posterior (recompilado, sin caché del
  navegador, en Chrome/Edge) esa extensión seguía sin mostrar la scrollbar personalizada en el
  navegador real. Solución final, a pedido del desarrollador: scrollbar global (`*::-webkit-scrollbar`
  y derivados) con `!important` en cada propiedad — deja de depender de que el selector alcance al
  elemento correcto. Sin tocar el HTML del control.
