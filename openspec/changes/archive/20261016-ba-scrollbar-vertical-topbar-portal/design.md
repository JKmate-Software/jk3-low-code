## Context

En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css`, `.top-bar` usa `position: sticky !important;
top: 0; height: 76px;` dentro de un layout flex (`#wrapper` → `aside#sidebar` + columna con
`.top-bar` y `.contenido`). Ni `html` ni `body` fijan `height`/`overflow`, así que el elemento que
scrollea es el documento completo (`html`/`body`). `position: sticky` solo cambia cómo se posiciona
`.top-bar` dentro de ese scroll de documento — no cambia qué elemento es el "scrolling box"— por eso
la scrollbar nativa del navegador, que pertenece al viewport/documento, se dibuja a lo largo de toda
la ventana y atraviesa visualmente la topbar. `.contenido` ya tiene `min-height: calc(100vh - 83px)`
pero no un alto máximo ni `overflow-y`, por lo que no actúa como contenedor de scroll propio. Ver
`proposal.md` - Why.

## Goals / Non-Goals

**Goals:**
- Que el "scrolling box" real pase a ser `.contenido` (o un wrapper directo que lo contenga), no
  `html`/`body`.
- Que el cambio viva en la plantilla compartida (`plantilla.css`/`plantilla.html` de "Portal de
  Tickets"), para que aplique a todos los formularios sin tocarlos uno por uno.

**Non-Goals:**
- No se cambia el comportamiento de `position: sticky` del sidebar interno
  (`portal_de_tickets/sidebar-sin-scroll-resoluciones-chicas` ya cubre el alto del sidebar en
  resoluciones chicas) — ese mecanismo queda igual.
- No se toca ningún formulario individual ni su `form.html`/`form.json` — el fix es 100% en la
  plantilla compartida.

## Decisions

- **Contener el scroll en `html`/`body` con `height: 100%; overflow: hidden` y mover el scroll a
  `.contenido` con `overflow-y: auto` y un alto explícito (`height: calc(100vh - 76px)`, ajustando el
  valor al alto real de `.top-bar`).** Alternativa descartada: cambiar `.top-bar` de `sticky` a
  `fixed` y agregarle `margin-top`/`padding-top` equivalente a `.contenido` — funciona pero es más
  frágil ante cambios futuros de alto de topbar (hay que sincronizar dos valores en vez de uno) y
  cambia el modelo de posicionamiento que ya usan otras reglas (`sidebar-sin-scroll-resoluciones-chicas`,
  `sidebar-ux`) que asumen `.top-bar` dentro del flujo flex normal, no `fixed`. Mantener `sticky` y
  mover el límite de scroll a `.contenido` preserva ese modelo con el mínimo cambio.
- **El alto exacto de `.contenido` se calcula a partir del alto real de `.top-bar` (76px más
  cualquier borde/padding)**, no un valor aproximado — para evitar un gap o un doble scroll residual
  si el alto de la topbar cambia en el futuro. Si se detecta que el alto de `.top-bar` varía por
  breakpoint (la regla `@media` en línea 197-204 sugiere ajustes responsivos del layout interno de la
  topbar, no de su alto), revisar que el cálculo siga siendo válido en esos breakpoints durante la
  implementación.

## Risks / Trade-offs

- [Fijar `overflow-y: auto` en `.contenido` puede introducir una segunda scrollbar si algún
  formulario puntual ya setea su propio `overflow`/`height` sobre un contenedor interno a
  `.contenido`] → Mitigación: verificar visualmente en al menos 2-3 formularios distintos (criterio de
  aceptación de la tarea) antes de dar el cambio por cerrado, prestando atención a overflow anidado.
- [`html, body { height: 100%; overflow: hidden }` es una regla global de la plantilla compartida y
  podría afectar algún modal/overlay que dependa de poder scrollear el `body` (p.ej. `#spinner`,
  `#spinner-grilla`, que usan `position: fixed` sobre el viewport)] → Mitigación: esos overlays ya usan
  `position: fixed` con `width/height: 100%` referidos al viewport, no al scroll de `body`, por lo que
  no deberían verse afectados; igual se verifica en la ronda de pruebas manuales.
