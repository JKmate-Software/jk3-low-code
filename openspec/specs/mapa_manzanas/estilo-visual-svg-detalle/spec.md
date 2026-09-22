# estilo-visual-svg-detalle Specification

## Purpose

Define el fondo y las dimensiones de dibujo del SVG de detalle de una manzana (`DibujarManzana`,
`<svg id='SvgManzana'>`) de forma que el mapa sea legible: sin áreas negras y con el LEGAJO de cada
parcela completo dentro de su rectángulo.

## Requirements

### Requirement: Fondo blanco del polígono de manzana
El polígono `class='Manzana'` que dibuja `DibujarManzana` en `<svg id='SvgManzana'>` SHALL
renderizarse con relleno blanco, en toda su superficie no cubierta por una `class='Parcela'`.

#### Scenario: Manzana con zonas sin parcela dibujada
- **WHEN** `DibujarManzana(codManzana)` dibuja el polígono `class='Manzana'` y hay superficie de la
  manzana no cubierta por ningún polígono `class='Parcela'`
- **THEN** esa superficie se ve blanca, no negra

### Requirement: Ancho de parcela suficiente para el LEGAJO completo
El rectángulo `class='Parcela'` de cada parcela, en `<svg id='SvgManzana'>`, SHALL dibujarse con un
ancho igual o mayor al necesario para que el `<text>` de su LEGAJO se muestre completo, sin reducir
el `font-size` calculado ni truncar el texto.

#### Scenario: LEGAJO más ancho que el rectángulo de datos crudos de la parcela
- **WHEN** `DibujarManzana(codManzana)` dibuja una parcela cuyo LEGAJO (ej. `MER-B-10-004`), al
  `font-size` calculado por el ancho/alto real de la parcela, es más ancho que el rectángulo que
  resultaría de usar directamente `X_PUNTO_UNO`..`X_PUNTO_CUATRO`/`Y_PUNTO_UNO`..`Y_PUNTO_CUATRO`
  sin ajuste
- **THEN** el rectángulo `class='Parcela'` dibujado es lo bastante ancho para mostrar el LEGAJO
  completo, centrado, sin cortarse contra el borde del rectángulo

#### Scenario: LEGAJO ya entra en el ancho real de la parcela
- **WHEN** el LEGAJO de una parcela ya entra dentro del ancho real de sus puntos, al `font-size`
  calculado
- **THEN** el rectángulo se sigue dibujando sin distorsión visible respecto al comportamiento
  previo
