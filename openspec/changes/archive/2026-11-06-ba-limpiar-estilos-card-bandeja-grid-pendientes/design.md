## Context

`#contenedor-mis-pendientes` (HTMLBOX `CONTROL_FORM_170772612`) y `#contenedor-bandejas-trabajo`
comparten las mismas clases Bootstrap `row g-3 py-2 row-cols-1 row-cols-sm-2 row-cols-md-3
row-cols-xl-6` y la misma clase de card `.card-bandeja-trabajo`. `row-cols-*` de Bootstrap reparte
el ancho en columnas de igual tamaño según la cantidad fija declarada en la clase, no según la
cantidad real de `.col` presentes — por eso 5 cards en un `row-cols-xl-6` dejan 1/6 de hueco.
`#contenedor-mis-pendientes` siempre renderiza una cantidad fija de 5 cards
(`renderizarCardsMisPendientes`, ver `proposal.md - Impact`); `#contenedor-bandejas-trabajo` en
cambio renderiza una cantidad variable de bandejas de equipo. Ver `proposal.md - Why` para la
motivación completa.

## Goals / Non-Goals

**Goals:**
- Que `#contenedor-mis-pendientes` nunca deje una columna vacía al final de la fila, para cualquier
  breakpoint, sabiendo que su cantidad de cards es fija (5).
- Que el mismo ajuste no rompa `#contenedor-bandejas-trabajo`, cuya cantidad de cards es variable.

**Non-Goals:**
- No se rediseña el sistema de breakpoints/columnas general del formulario, solo el comportamiento
  de estos dos contenedores de cards.
- No se toca el contenido ni el markup interno de cada card (`htmlCardMisPendiente`/la función
  equivalente de bandejas de equipo), solo el contenedor y la hoja de estilos inyectada.

## Decisions

**Decisión: ajustar vía CSS (flexbox) en vez de recalcular `row-cols-*` por JS según la cantidad de
cards.**

Alternativas consideradas:
- *Recalcular `row-cols-*` en JS* según `conteo` antes de renderizar (ej. para 5 cards usar
  `row-cols-xl-5` en vez de `row-cols-xl-6`): funciona para `#contenedor-mis-pendientes` porque su
  cantidad es fija, pero es frágil si el número de cards de "Mis pendientes" cambia en el futuro
  (habría que tocar JS de nuevo) y no sirve para `#contenedor-bandejas-trabajo`, cuya cantidad varía
  por filtro/familia.
- *Flexbox con `flex-grow`/`flex-basis` en `.col` en vez de `row-cols-*`* (elegida): agregar una
  regla CSS acotada a estos dos contenedores (ej. `#contenedor-mis-pendientes, #contenedor-bandejas-trabajo
  { display:flex; flex-wrap:wrap; } ... > .col { flex: 1 1 <ancho-mínimo-por-breakpoint>; }`,
  usando `clamp()`/media queries equivalentes a los breakpoints `sm/md/xl` ya usados) hace que las
  cards presentes siempre repartan el 100% del ancho disponible sin importar la cantidad, sin
  depender de recalcular nada en JS ni de conocer de antemano cuántas cards habrá. Es la opción más
  robusta para ambos contenedores con una sola regla.

La regla CSS nueva se agrega en la misma hoja de estilos inyectada
(`#estilo-bandejas-trabajo` en `eventos/170421179-FORM_SCRIPTS.js`), junto a la simplificación de
`.card-bandeja-trabajo` — no se crea un segundo `<style>` ni un archivo CSS aparte.

## Risks / Trade-offs

- [Cambiar `row-cols-*` por flexbox puede alterar sutilmente el ancho de cada card en breakpoints
  intermedios (ej. entre `md` y `xl`) si el `flex-basis` elegido no replica exactamente las
  fracciones de Bootstrap] → Mitigación: calcular el `flex-basis` de cada breakpoint como el mismo
  porcentaage que ya da `row-cols-sm-2`/`row-cols-md-3`/`row-cols-xl-6` hoy (50%/33.33%/16.66%
  menos el gap de `g-3`), y verificar visualmente con `capturar_vista_previa_formulario` en los
  anchos típicos (mobile, `md`, `xl`) antes de dar el cambio por terminado.
- [El fix aplica a dos contenedores que comparten clase — un error de selector podría afectar sin
  querer otro bloque de cards fuera de alcance] → Mitigación: acotar la regla nueva por `id`
  (`#contenedor-mis-pendientes`, `#contenedor-bandejas-trabajo`), no por la clase genérica `.row` ni
  `.col` a secas.
