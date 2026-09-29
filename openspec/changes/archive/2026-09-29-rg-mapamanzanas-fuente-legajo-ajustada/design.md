## Context

Ver `proposal.md - Why`. Todo el cambio vive en `eventos/1002011517-FORM_SCRIPTS.js` de
`abm/mapaManzanas`. Estado actual de la vista de detalle (`DibujarManzana`):

- Por cada parcela se arma `<a id=P_<COD_PARCELA>><polygon id=<COD_PARCELA> class='Parcela' .../>
  <text>LEGAJO</text><text class='NombreInhumado'>...</text></a>`, todo dentro de
  `<svg id='SvgManzana'>`, en el orden en que llega `datosMapaPacXMan`. En SVG el último elemento
  dibujado queda arriba, así que cada parcela tapa el texto de la anterior si se superponen.
- `fuente = (Math.min(anchoParcelaReal, altoParcelaReal) <= 100) ? 14 : 19` (línea ~286).
- Después de `$("#TablaDatos").html(...)` corren `ensancharParcelasParaLegajo()` (estira los puntos X
  del polígono si el LEGAJO no entra) y `ajustarNombresParcela()` (parte/achica el nombre dentro del
  bbox del polígono). Esta última encuentra el LEGAJO y el polígono por `previousElementSibling`.
- `pintarParcelas`, `Alerta` y el hover (`.Parcela:hover`) operan sobre el `<polygon>` por su `id`
  (`#<COD_PARCELA>`); el tooltip/doble click sobre el `<a id=P_...>` / el `<polygon>`. Los textos ya
  tienen `pointer-events: none` (`#SvgManzana a text`).

Datos reales (producción del cliente): parcelas contiguas (`GAP_DERECHA = 0`), devueltas con X
decreciente; Ceibeño 120×220, Recuerdo 100×200; legajos de hasta 20 caracteres.

## Goals / Non-Goals

**Goals:**
- Polígonos siempre con sus puntos reales; el LEGAJO entra reduciendo su `font-size`.
- Textos siempre visibles por encima de todas las parcelas, sin depender del orden del SP.
- Cero regresiones en tooltip, doble click, hover, `Alerta()`, modos y leyenda.

**Non-Goals:**
- No se cambia el tope de fuente (14/19) ni la lógica de wrap del nombre más allá de su vinculación
  con el polígono.
- No se toca `BuscarTodasLasManzanas`/`<svg id='SvgManzana2'>`, ni el SP, ni los datos.

## Decisions

### 1. Reducir la fuente del LEGAJO en vez de ensanchar la parcela
Nueva función (ej. `ajustarFuenteLegajos()`), que corre después de insertar el HTML: para cada
LEGAJO mide el ancho con `medirAnchoTextoSvg`/`getComputedTextLength()` y baja el `font-size` de a 1
desde el tope actual (14 o 19, el valor que ya calcula `DibujarManzana`) hasta que
`anchoTexto + padding * 2 <= bbox.width` del polígono, con un piso mínimo (ej. 6). Si en el piso
tampoco entra (parcela extremadamente angosta), se deja en el piso sin truncar.
`ensancharParcelasParaLegajo()` deja de invocarse y su cuerpo queda comentado con la fecha, siguiendo
la convención del repo de no borrar código.

**Por qué**: es el único enfoque que respeta la geometría real con parcelas contiguas. Con legajos de
12 caracteres en parcelas de 120, la fuente queda en ~15–16, más grande que el 14 que ya se usa en
parcelas de 100.
**Alternativa descartada**: mantener el ensanchado pero limitarlo al espacio libre entre vecinas.
Con `GAP_DERECHA = 0` ese espacio es cero, así que en la práctica no resuelve nada y agrega cálculo
de vecindad.
**Alternativa descartada**: fórmula por cantidad de caracteres. El ancho real depende del glifo;
medir es exacto y ya es el patrón del archivo.

### 2. Capa de textos separada, dibujada después de todas las parcelas
`DibujarManzana` arma dos strings: `plantillaParcela` (solo los `<a id=P_...><polygon .../></a>`) y
`plantillaTextos` (los `<text>` de LEGAJO y NombreInhumado de todas las parcelas), y los concatena
como `...polígonos... <g class='CapaTextos'>...textos...</g></svg>`. Cada `<text>` lleva
`data-cod-parcela='<COD_PARCELA>'` (y el LEGAJO una clase propia, ej. `class='LegajoParcela'`)
para vincularlo con su `<polygon id=<COD_PARCELA>>`. La regla CSS de `pointer-events: none` se
amplía para cubrir `.CapaTextos text` (hoy apunta a `#SvgManzana a text`), de modo que el mouse
atraviese los textos y el hover/doble click/tooltip sigan cayendo en el polígono.

**Por qué**: el orden de pintado en SVG es el orden del documento; poner todos los textos al final es
la forma estándar y no depende de ordenar el dataset.
**Alternativa descartada**: ordenar `resultados2` en el cliente (o agregar `ORDER BY` al SP). Solo
cambia quién tapa a quién; con fuente ajustada ya no hay superposición, pero la capa separada es la
garantía robusta aunque un texto quede más ancho que su parcela (piso de fuente).

### 3. `ajustarNombresParcela()` vinculada por `data-cod-parcela`
Al no ser más hermanos del polígono, el nombre y el LEGAJO se localizan con
`$("#" + codParcela)` (polígono) y `$(".LegajoParcela[data-cod-parcela='" + codParcela + "']")`.
El bbox usado es el del polígono sin modificar, así que el nombre queda dentro del ancho real. Debe
correr después de `ajustarFuenteLegajos()`, porque usa el bbox del LEGAJO ya achicado para calcular
`areaTop`.

### 4. Convenciones JS aplicadas (convenciones-jkmate:jk3-javascript-conventions)
Código nuevo: selección de elementos con jQuery (`$(...)`, `.each`, `.get(0)` para acceder a las
APIs SVG nativas `getBBox()`/`getComputedTextLength()`), variables con `let`/`var`, camelCase en
español, líneas de ≤120 caracteres, sin `alert()`. El código existente que se reemplaza se comenta con
fecha, no se borra.

## Risks / Trade-offs

- [En parcelas angostas con legajos muy largos, ej. 20 caracteres en Jardin Sagrada Familia, la
  fuente puede bajar bastante (≈10) y costar leerla sin zoom] → Mitigación: el mapa tiene Panzoom
  (`maxScale: 12`), así que con zoom se lee bien; el piso evita que desaparezca. Se acepta, porque es
  preferible a que se corte el texto.
- [Si en el piso el LEGAJO aún no entra, desborda un poco la parcela] → Queda visible igual gracias a
  la capa de textos (Decisión 2); no se trunca.
- [Mover los textos fuera del `<a>` puede afectar selectores que dependen de esa estructura] →
  Verificado en el código: `pintarParcelas`, `Alerta` y el hover usan `#<COD_PARCELA>`, y el
  doble click se engancha a `*[id*=P_]`; ninguno depende de que el texto esté adentro del `<a>`. Lo
  cubren los tests existentes de Playwright (modos, resaltado de `Alerta()`).
- [El cambio de fuente es visible en todos los parques, no solo en Ceibeño] → Es la intención
  (Recuerdo también tiene ~5 unidades de ensanchado hoy); en parcelas donde el LEGAJO ya entra no
  cambia nada.

## Migration Plan

Solo JS de evento: editar `1002011517-FORM_SCRIPTS.js`, `compilar_y_previsualizar` y verificar.
Rollback: restaurar la versión anterior del archivo desde git (el ensanchado queda comentado, así que
también se puede reactivar descomentando).
