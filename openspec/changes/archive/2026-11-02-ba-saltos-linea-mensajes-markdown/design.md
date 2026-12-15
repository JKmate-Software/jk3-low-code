## Context

Ver `proposal.md` - Why. El cambio toca 4 formularios Low-Code distintos (`detalleTicket`,
`detalleTicketInterno`, `misTareas`, `pruebaAdjuntos`), cada uno con su propio `.js` de eventos ya
compilado — no hay un lugar centralizado donde configurar `marked` una sola vez para todos. La
skill `convenciones-jkmate:jk3-javascript-conventions` no define una convención propia sobre cómo
preservar saltos de línea de un `TEXTAREA` al insertarlo en HTML ni sobre escapar HTML de texto
plano de usuario; las decisiones de esta sección son del change, no una convención ya resuelta del
repo.

## Goals / Non-Goals

**Goals:**
- Que un salto de línea simple (`\n`) escrito por el usuario se vea como tal en cada uno de los 6
  puntos de renderizado relevados en `proposal.md` - Impact.
- Mantener, en los 5 puntos que usan `marked.parse(...)`, el resto del Markdown ya soportado
  (negrita, listas, encabezados, separadores) sin cambios de comportamiento.

**Non-Goals:**
- No se decide ni se implementa un fix general de XSS/escape de HTML para `item.MENSAJE` en
  `misTareas` — se documenta como hallazgo relacionado en `tasks.md`, pero no bloquea este change
  (fuera del alcance pedido por la tarea 6551, que es puramente de visualización de saltos de línea).
- No se centraliza la configuración de `marked` en un único punto compartido entre formularios — no
  existe ese punto hoy (cada formulario tiene su propio `FORM_SCRIPTS.js`) y crearlo sería un
  cambio de arquitectura no pedido.

## Decisions

### 1. Casos con `marked.parse(...)`: agregar `{ breaks: true }`
Los 5 call-sites de `marked.parse(texto)` sin la opción `breaks` (detalleTicket líneas ~58/~543;
detalleTicketInterno líneas ~174/~775/~1372) pasan a `marked.parse(texto, { breaks: true })`.

**Alternativa descartada**: reemplazar `\n` por `<br>` antes de pasar el texto a `marked.parse` —
se descarta porque interfiere con la propia sintaxis de Markdown (una lista o un párrafo con `\n`
intermedio cambiaría de significado si ya se le inyectan `<br>` a mano). La opción nativa
`breaks: true` de `marked` es exactamente el mecanismo pensado para esto (modo GFM: un solo salto de
línea en el markdown se traduce a `<br>` en el HTML de salida) y es el mismo patrón que ya usa
`misTareas` para `tarea.DESCRIPCION` (líneas ~689/693/696) — se adopta por consistencia con código
ya existente y validado en el propio repo.

### 2. Casos de texto plano (sin Markdown): `item.MENSAJE` en misTareas y `m.MENSAJE` en pruebaAdjuntos
Estos dos insertan el texto directamente en un `<div>`/`<span>`, sin pasar por `marked`. Se opta por
agregar `white-space: pre-wrap` (o `pre-line`, si no hace falta preservar espacios múltiples) al
contenedor que ya envuelve el texto, en vez de reemplazar `\n` por `<br>` al construir el string.

**Por qué `white-space` y no `<br>`**: no requiere tocar la lógica de armado del string (solo un
estilo en el contenedor existente), es reversible con un solo cambio de CSS, y evita un paso de
transformación de texto adicional que tendría que coexistir con el escape de HTML si en el futuro
se decide sanitizar `item.MENSAJE` (ver Non-Goals). El caso de `pruebaAdjuntos` ya envuelve el texto
en un `<div>` propio (`$("<div>").text(m.MENSAJE).html()`) — ese `<div>` es el contenedor al que se
le agrega el estilo. En `misTareas`, el `<span class="small text-dark fw-medium">` es ese
contenedor.

## Risks / Trade-offs

- [`{ breaks: true }` podría cambiar el render de algún mensaje ya guardado que dependa del
  comportamiento actual de `marked` sin breaks (ej. un mensaje con un `\n` intermedio dentro de un
  párrafo largo que hoy se ve unido y con este cambio pasa a verse en dos líneas)] → Es exactamente
  el comportamiento pedido por la tarea 6551 para todos los mensajes existentes y nuevos; no hay
  mitigación necesaria, es el efecto esperado.
- [`white-space: pre-wrap` en el contenedor de `misTareas`/`pruebaAdjuntos` podría alterar el
  wrapping visual si el contenedor tiene un ancho fijo chico] → Verificar visualmente con
  `compilar_y_previsualizar` tras el cambio (protocolo obligatorio del repo) en ambos formularios,
  con un mensaje de prueba largo con saltos de línea.

## Migration Plan

No aplica (sin cambios de esquema de BD ni de datos ya guardados — el `\n` ya persiste
correctamente, solo cambia cómo se renderiza).
