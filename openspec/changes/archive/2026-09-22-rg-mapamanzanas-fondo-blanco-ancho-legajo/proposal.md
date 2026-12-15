## Why

En la vista de detalle de una manzana de `abm/mapaManzanas`, el SVG generado en el cliente tiene dos
defectos visuales que dificultan la lectura del mapa: el polígono de fondo de la manzana se dibuja
sin color de relleno explícito (por lo que el navegador aplica el negro por defecto de SVG) y el
texto del LEGAJO de cada parcela se desborda del ancho de su rectángulo, superponiéndose con las
parcelas vecinas. El desarrollador lo pidió a partir de tres capturas de pantalla reales del
formulario en uso.

## What Changes

- El polígono `class='Manzana'` (fondo de la vista de detalle, `<svg id='SvgManzana'>`) pasa a
  dibujarse con relleno blanco explícito en vez de heredar el negro por defecto de SVG.
- El ancho de cada rectángulo de Parcela en esa misma vista se agranda respecto al ancho real
  provisto por los puntos de la BD, lo suficiente para que el texto del LEGAJO se lea completo sin
  achicar la fuente ni truncar el texto.

## Capabilities

### New Capabilities
- `mapa_manzanas/estilo-visual-svg-detalle`: fondo blanco del polígono de manzana y ancho de
  parcela suficiente para mostrar el LEGAJO completo, en la vista de detalle SVG de una manzana.

### Modified Capabilities
(ninguna — `mapa_manzanas/modos-coloreado-parcelas` no cambia: ese spec cubre los modos de
coloreado de parcelas por estado/mantenimiento/tipo de contrato, no el fondo del polígono de
manzana ni el ancho de los rectángulos de parcela)

## Impact

- **Código/formulario:** `abm/mapaManzanas` (`JK3-ADA/Forms/1002011517-mapaManzanas`), evento
  `eventos/1002011517-FORM_SCRIPTS.js` — función que arma la plantilla del `<svg id='SvgManzana'>`
  de la vista de detalle de una manzana (polígono `class='Manzana'` y el bloque que arma cada
  `class='Parcela'` con su `<text>` de LEGAJO). Es código de evento ya existente: se edita
  directamente el `.js`, sin tools MCP de estructura.
- **Base de datos:** sin cambios de esquema.
- **Dependencias nuevas a declarar:** ninguna — no se agrega webservice/browser/reporte.
- **Fuera de alcance:** la vista "Todas las Manzanas" (`<svg id='SvgManzana2'>`, función
  `BuscarTodasLasManzanas`) no tiene este problema — cada polígono de manzana ya recibe un `fill`
  explícito por color (`COLOR_WEB` o blanco por defecto), así que no se toca. Tampoco se modifican
  los modos de coloreado (`mapa_manzanas/modos-coloreado-parcelas`) ni el cálculo de qué color le
  corresponde a cada parcela.
