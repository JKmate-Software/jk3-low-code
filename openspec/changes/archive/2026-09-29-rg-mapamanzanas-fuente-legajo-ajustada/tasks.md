## 1. Capa de textos separada en DibujarManzana

- [x] 1.1 En `eventos/1002011517-FORM_SCRIPTS.js`, dentro de `DibujarManzana`, separar el armado de
      cada parcela en dos strings: `plantillaParcela` solo con `<a id=P_<COD_PARCELA>><polygon .../></a>`
      y `plantillaTextos` con el `<text class='LegajoParcela' data-cod-parcela='<COD_PARCELA>'>` y el
      `<text class='NombreInhumado' data-cod-parcela='<COD_PARCELA>'>`; cerrar el SVG como
      `plantillaParcela + "<g class='CapaTextos'>" + plantillaTextos + "</g></svg>"`. Verificar
      leyendo el archivo que ningún `<text>` quedó dentro de un `<a id=P_...>`.
- [x] 1.2 Ampliar la regla CSS del `<style>` embebido para que `pointer-events: none` cubra
      `#SvgManzana .CapaTextos text` y verificar que la regla quedó en el string de `plantilla`.

## 2. Fuente del LEGAJO ajustada al ancho

- [x] 2.1 Agregar la función `ajustarFuenteLegajos()` (jQuery para seleccionar, `.get(0)` para
      `getBBox()`/`medirAnchoTextoSvg`) que, por cada `.LegajoParcela`, baje el `font-size` de a 1
      desde el valor inicial (14/19) hasta que `ancho + padding*2 <= bbox.width` del
      `<polygon id=<COD_PARCELA>>`, con piso 6; verificar que el archivo parsea sin errores (sin
      errores de consola al dibujar una manzana en la vista previa).
- [x] 2.2 Dejar de invocar `ensancharParcelasParaLegajo()` en `DibujarManzana`, comentando la llamada
      y el cuerpo de la función con la fecha (no borrar), e invocar `ajustarFuenteLegajos()` en su
      lugar, antes de `ajustarNombresParcela()`; verificar leyendo el archivo el orden de las
      llamadas.

## 3. Nombre del inhumado vinculado por COD_PARCELA

- [x] 3.1 Reescribir la localización de polígono/LEGAJO en `ajustarNombresParcela()` para que use
      `data-cod-parcela` (`$("#" + cod)` y `.LegajoParcela[data-cod-parcela=...]`) en vez de
      `previousElementSibling`, manteniendo la lógica de wrap/fuente existente; verificar dibujando
      una manzana con inhumados que el nombre queda dentro del bbox real de su parcela.

- [x] 3.2 (Agregada 2026-09-29 tras la verificación manual en CPC-C, parcelas 50×50: los nombres
      desbordaban tapando el LEGAJO y la parcela vecina.) En `ajustarNombresParcela()`: medir el nombre
      completo (no la mitad), exigir que cada línea entre en el ancho (`lineasEntranEnAncho`), no
      superar la fuente del LEGAJO y limitar las líneas al alto disponible cortando con `...`.
      Código aplicado; verificar con 4.1 + 5.1/5.4.

## 4. Compilación

- [x] 4.1 (Re-abrir tras 3.2; recompilado por el desarrollador 2026-09-29) Ejecutar `compilar_y_previsualizar` del formulario `abm/mapaManzanas` y confirmar
      `exitoso: true`.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): en `playwright/specs/mapa-manzanas.spec.js`, reemplazar el
      test "el rectangulo de cada parcela es igual o mas ancho que su LEGAJO renderizado" por:
      (a) los puntos de cada `<polygon class='Parcela'>` coinciden con los de
      `window.datosParcelasManzanaActual` (menos `menorX`/`menorY`), es decir, no se ensancha;
      (b) el ancho de cada `.LegajoParcela` (`getComputedTextLength`) + padding es ≤ al ancho del bbox
      de su polígono (salvo las que quedaron en el piso de fuente);
      (c) ningún `<text>` está dentro de un `<a id=P_...>` y todos están en `g.CapaTextos`, después de
      los polígonos. Correr la suite completa y verificar que siguen pasando los tests existentes de
      modos, exclusión mutua, `Alerta()` y fondo blanco.
- [x] 5.2 Testing con Claude in Chrome: en DESARROLLO, dibujar una manzana densa (ej. `MANZANA 5B02`,
      `COD_MANZANA` 1281) y comprobar hover amarillo, tooltip y doble click (abre
      `MODA_INFO_PARCELAS`) haciendo el puntero sobre el texto de la parcela.
      (Hecho 2026-09-29 con un spec Playwright temporal en lugar de Claude in Chrome, que no estaba
      disponible: manzana 1310 con 20 NOMBRE_INHUMADO inyectados en la respuesta de datosMapaPacXMan;
      los 20 nombres quedaron dentro de su parcela, el puntero sobre el LEGAJO cae en el polígono,
      hover amarillo + tooltip OK y el doble click abre MODA_INFO_PARCELAS con el COD_PARCELA correcto.)
- [x] 5.4 Agregar a `playwright/specs/mapa-manzanas.spec.js` un test que inyecte `NOMBRE_INHUMADO` largos
      en la respuesta de `datosMapaPacXMan` (mismo mecanismo que el spec temporal de 5.2) y verifique
      que cada `tspan` del nombre queda dentro del bbox de su parcela y por debajo del LEGAJO; correr el
      spec del formulario completo.
- [x] 5.3 Verificación manual (requiere confirmación del desarrollador, idealmente con captura): en la
      base del cliente, abrir un jardín "Jardin …" de JARDINES DE PAZ CEIBEÑOS (ej. Jardin
      Resureccion, `COD_MANZANA` 1000000006, y Jardin Sagrada Familia, 1000000002, con legajos de
      hasta 20 caracteres) y confirmar que LEGAJO y nombre del inhumado se leen completos, sin cortes
      por la izquierda, y que las parcelas no se superponen.
      (Confirmado 2026-09-29: el desarrollador informa OK del cliente en su base de producción.)
