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

- **Scopear a `.scroll-personalizado` en vez de un `::-webkit-scrollbar` global**: el HTML del control
  ya usa esa clase en el contenedor (`#ticket-card.scroll-personalizado`), así que scopear reutiliza una
  convención ya presente sin arriesgar cambiar el aspecto de scrollbars nativas no relacionadas en el
  resto de la plantilla (grillas, dropdowns, `.contenido`). Alternativa descartada: dejarlo global, igual
  al código actual — se descartó porque afectaría todo scroll de la plantilla, no solo el pedido.
  Confirmado con el desarrollador.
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
