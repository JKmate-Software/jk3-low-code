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

### Requirement: Fuente del LEGAJO ajustada al ancho real de la parcela
En `<svg id='SvgManzana'>` (vista de detalle dibujada por `DibujarManzana`), el `<text>` del LEGAJO
de cada `class='Parcela'` SHALL mostrarse completo, centrado y dentro del ancho real del rectángulo
definido por `X_PUNTO_UNO`..`X_PUNTO_CUATRO` de `datosMapaPacXMan`, usando el mayor `font-size` que
entre en ese ancho sin superar el tope actual (19 para parcelas cuyo menor lado es mayor a 100, 14 en
el resto). El rectángulo `class='Parcela'` SHALL dibujarse siempre con sus puntos reales, sin
ensancharse.

#### Scenario: LEGAJO largo en parcela de 120 de ancho (Jardin … de JARDINES DE PAZ CEIBEÑOS)
- **WHEN** `DibujarManzana(codManzana)` dibuja una parcela de 120×220 cuyo LEGAJO (ej.
  `CEC-C-28-003` o uno de 20 caracteres de Jardin Sagrada Familia) no entra en 120 al `font-size` 19
- **THEN** el LEGAJO se dibuja completo con un `font-size` menor a 19, su ancho renderizado queda
  dentro del ancho real de la parcela, y los puntos del `<polygon class='Parcela'>` son los mismos
  que devolvió `datosMapaPacXMan` (ajustados solo por `menorX`/`menorY`)

#### Scenario: LEGAJO que ya entra al font-size tope
- **WHEN** el LEGAJO de una parcela entra en su ancho real al `font-size` tope que le corresponde
- **THEN** se dibuja con ese `font-size` tope, sin cambios respecto al comportamiento previo

### Requirement: Textos de parcela siempre visibles sobre las parcelas vecinas
En `<svg id='SvgManzana'>`, ningún rectángulo `class='Parcela'` SHALL tapar el LEGAJO ni el nombre
del inhumado (`class='NombreInhumado'`) de otra parcela, sin importar el orden en que
`datosMapaPacXMan` devuelva las parcelas. El nombre del inhumado SHALL ajustarse al ancho y al alto
reales de su parcela, debajo del LEGAJO y sin superponerse con él, con un `font-size` que no supere
el del LEGAJO; si ni con la fuente mínima entra completo, SHALL cortarse con `...`. El tooltip, el doble click (abre `/abm/infoparcelas`), el hover amarillo, el resaltado de la
parcela seleccionada y el repintado por modo (Estados / Mantenimientos / Tipos Contratos) SHALL seguir
funcionando igual que antes.

#### Scenario: Parcelas contiguas devueltas de derecha a izquierda
- **WHEN** `DibujarManzana(codManzana)` dibuja una fila de parcelas contiguas (sin espacio entre
  ellas) que `datosMapaPacXMan` devuelve con X decreciente
- **THEN** el LEGAJO y el nombre del inhumado de cada parcela se leen completos, sin cortes por el
  borde izquierdo ni derecho de la parcela

#### Scenario: Nombre largo en parcela chica (manzanas CPC-x de JARDINES DE PAZ CEIBEÑOS, 50×50)
- **WHEN** `DibujarManzana(codManzana)` dibuja una parcela de 50×50 con LEGAJO `CPC-C-6-001` y
  `NOMBRE_INHUMADO` de varias palabras (ej. `DAVILA MARROQUIN LETICIA GUADALUPE`)
- **THEN** todas las líneas del nombre quedan dentro del rectángulo de la parcela, por debajo del
  LEGAJO, sin taparlo ni invadir la parcela vecina

#### Scenario: Interacción con la parcela intacta
- **WHEN** el usuario pasa el mouse, hace doble click o recibe el resaltado de `Alerta()` sobre una
  parcela, o cambia de modo con `CHECKMANTENIMIENTOS`/`CHECKTIPOSCONTR`
- **THEN** la parcela responde igual que antes del cambio (tooltip, hover amarillo, modal
  `MODA_INFO_PARCELAS`, color del modo activo), aunque el puntero esté sobre su texto
