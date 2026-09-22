## Context

Ver `proposal.md - Why`. Todo el cambio vive en una sola función de un solo archivo:
`DibujarManzana(codManzana)` en `eventos/1002011517-FORM_SCRIPTS.js`, que arma el string HTML del
`<svg id='SvgManzana'>` y lo inyecta en `#TablaDatos` (líneas ~171-350 aprox. del archivo).

El patrón de "medir y ajustar después de insertar en el DOM" ya existe en este mismo archivo:
`ajustarNombresParcela()` corre después de `$("#TablaDatos").html(...)`, recorre cada `<text
class='NombreInhumado'>` insertado, mide con `getBBox()`/`getComputedTextLength()`
(`medirAnchoTextoSvg`) y ajusta posición/wrap del nombre del inhumado según el tamaño real del
`<polygon>` de la parcela. Este change reutiliza el mismo patrón para el LEGAJO en vez de introducir
un mecanismo nuevo.

## Goals / Non-Goals

**Goals:**
- Fondo blanco del polígono `class='Manzana'` en la vista de detalle.
- Ancho del rectángulo de cada `class='Parcela'` suficiente para el LEGAJO completo, sin tocar
  `font-size` ni truncar texto.

**Non-Goals:**
- No se toca la vista "Todas las Manzanas" (`SvgManzana2`/`BuscarTodasLasManzanas`) — ya tiene fill
  explícito por color.
- No se resuelve en este change ninguna posible superposición visual con parcelas vecinas cuando el
  LEGAJO es muy largo respecto al ancho real de la parcela; ver Riesgos.
- No se cambian los modos de coloreado (`mapa_manzanas/modos-coloreado-parcelas`) ni las
  coordenadas reales (`X_PUNTO_*`/`Y_PUNTO_*`) que vienen de `datosMapaPacXMan` — solo el ancho con
  el que se dibuja el rectángulo en pantalla.

## Decisions

### Fondo del polígono de manzana: `fill` inline en el propio `<polygon class='Manzana'>`
Se agrega `style='fill:white;'` (o atributo `fill='white'`) directo en el string del polígono de
manzana (línea ~228), en vez de agregar una regla `fill: white;` a la clase CSS `.Manzana` del
`<style>` embebido.

**Por qué**: la clase `.Manzana` es compartida por nombre (no por `<style>` scoped) con el `<style>`
de `BuscarTodasLasManzanas` (la otra vista, `SvgManzana2`), donde cada polígono de manzana ya trae
su propio `fill` inline con el color real. Un `fill` inline en el polígono de fondo de
`DibujarManzana` no puede afectar a esa otra vista (los `<style>` de ambas plantillas nunca
coexisten en el DOM al mismo tiempo — se sobreescribe todo el contenido de `#TablaDatos`/
`#TablaDatosManzana` cada vez), pero mantener el cambio inline y acotado a la única línea que hoy
carece de `fill` es más simple de revisar que tocar la regla CSS compartida.

**Alternativa descartada**: agregar `fill: white;` a la regla `.Manzana` del `<style>` de
`DibujarManzana` — funciona igual (nada más usa esa clase en esa plantilla puntual) pero es una
regla de más para lograr lo mismo que un atributo en la única línea afectada.

### Ancho de parcela: medir el LEGAJO renderizado y ensanchar el `<polygon class='Parcela'>` alrededor de su centro
Después de insertar el HTML en `#TablaDatos` (mismo punto donde ya corre `ajustarNombresParcela()`),
para cada `<polygon class='Parcela'>` se mide el `<text>` de LEGAJO ya renderizado con
`getComputedTextLength()` (la misma utilidad `medirAnchoTextoSvg` ya usada para
`NombreInhumado`). Si el ancho medido del texto (+ un padding fijo pequeño) supera el ancho actual
del rectángulo, se recalculan los 4 puntos X del polígono estirándolo simétricamente alrededor de
su centro horizontal (`xCentroLegajo`, ya calculado en el bloque existente) hasta cubrir ese ancho.
Si el texto ya entra, el polígono no se toca.

**Por qué esta y no una fórmula de ancho por cantidad de caracteres**: el ancho real de un glifo
varía por carácter y por `font-size` (que a su vez varía según el tamaño de la parcela, ver
`fuente` en el código existente) — medir con `getComputedTextLength()` da el ancho exacto ya
renderizado, evitando una tabla de anchos por carácter o un factor arbitrario que quedaría
descalibrado ante cualquier cambio futuro de fuente/tamaño. Es además el mismo mecanismo que el
código ya usa un bloque más abajo para el nombre del inhumado, así que no introduce un patrón
nuevo.

**Alternativa descartada**: aplicar un multiplicador fijo (ej. `anchoParcelaReal * 1.3`) al ancho de
todas las parcelas al construir la plantilla. Más simple, pero ensancha por igual parcelas donde el
LEGAJO ya entra (cambio visual innecesario) y puede seguir quedando corto en legajos largos sobre
parcelas angostas — no resuelve el caso real de la Captura 03 con la misma precisión.

## Risks / Trade-offs

- **Ensanchar una parcela puede superponerse visualmente con la parcela vecina** cuando el LEGAJO es
  bastante más largo que el ancho real disponible (parcelas angostas en una fila apretada, como en
  la Captura de pantalla 03). El pedido explícito del desarrollador es priorizar mostrar el LEGAJO
  completo por sobre no ensanchar — se acepta esta superposición como trade-off conocido en vez de
  truncar o achicar la fuente. Mitigación parcial: el ensanchado es simétrico alrededor del centro
  (no todo hacia un solo lado) y solo ocurre cuando el texto realmente no entra, así que el impacto
  se limita a los legajos largos en parcelas angostas, no a todo el mapa.
- **`getComputedTextLength()` requiere que el `<text>` ya esté en el DOM y visible** (no funciona
  sobre un string todavía no insertado) — por eso el ajuste va en el mismo punto que
  `ajustarNombresParcela()`, después de `$("#TablaDatos").html(...)`, no al construir el string de
  `plantillaParcela`.
