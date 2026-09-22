## 1. Fondo blanco del polígono de manzana

- [x] 1.1 En `eventos/1002011517-FORM_SCRIPTS.js`, editar el string del `<polygon class='Manzana'
      points='...` dentro de `DibujarManzana` (línea ~228) para que incluya un `fill` blanco
      explícito (ej. `style='fill:white;'`), y verificar leyendo el archivo que la línea editada
      contiene ese `fill` en el `<polygon class='Manzana'`.

## 2. Ancho de parcela ajustado al LEGAJO renderizado

- [x] 2.1 En `eventos/1002011517-FORM_SCRIPTS.js`, agregar la función de ensanchado descrita en
      `design.md` (medir cada `<text>` de LEGAJO ya insertado con `medirAnchoTextoSvg`/
      `getComputedTextLength()` y, si supera el ancho actual del `<polygon class='Parcela'>`
      correspondiente, recalcular sus 4 puntos X estirándolo simétricamente alrededor de
      `xCentroLegajo`) y verificar que la función existe y no genera errores de sintaxis (lint/
      parseo del archivo).
- [x] 2.2 Invocar esa función en `DibujarManzana`, en el mismo punto donde ya se llama
      `ajustarNombresParcela()` (después de `$("#TablaDatos").html(plantilla+plantillaParcela)`),
      y verificar leyendo el archivo que la llamada quedó agregada junto a la existente.
- [x] 2.3 Confirmar que `BuscarTodasLasManzanas`/`<svg id='SvgManzana2'>` no se modifican (diff del
      archivo acotado a las funciones `DibujarManzana` y la nueva función de ensanchado).

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): actualizar `playwright/specs/mapa-manzanas.spec.js`
      (reutilizando el helper `dibujarManzanaHabilitada(page)` ya existente) agregando un test que,
      tras dibujar una manzana habilitada, lea con `page.evaluate` el atributo `fill`/`style` del
      `<polygon class='Manzana'>` y confirme que es blanco (no negro/vacío), y un test que localice
      una parcela cuyo LEGAJO sea largo relativo al ancho real de sus puntos (usando
      `window.datosParcelasManzanaActual`, mismo criterio que usa el spec existente para el color) y
      confirme que el ancho renderizado del `<polygon class='Parcela'>` correspondiente (bounding
      box) es igual o mayor al ancho del `<text>` de su LEGAJO.
- [x] 3.2 Verificación manual: dibujar en el navegador una manzana con parcelas densas como las de
      las capturas del desarrollador (varias parcelas coloreadas, LEGAJOs largos tipo
      `MER-B-10-004`) y confirmar visualmente que no queda ninguna zona negra y que los LEGAJOs se
      leen completos dentro de su rectángulo. Requiere confirmación explícita del desarrollador
      (idealmente con captura) antes de dar la tarea por cerrada.
