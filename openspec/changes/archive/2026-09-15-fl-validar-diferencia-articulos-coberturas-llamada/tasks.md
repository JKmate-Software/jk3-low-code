## 1. Implementación en llamada_art (100384996)

- [x] 1.1 Editar `eventos/100384996-FORM_SCRIPTS.js`: en `iniciarValidacion()` (línea ~1147),
      reemplazar `const diferencia = $("#lblDiferencia").text(); if (diferencia === "$ 0,00" ||
      diferencia === "$ -0,00")` por una consulta directa a `PROC_GET_TOTALES_ART_COB_LLAM`
      (`await WebserviceJKMT.Ejecutar(...)`) y comparar `Math.abs(DIFERENCIA_NUM) <= 0.01`, dentro
      del mismo `try/catch` que ya envuelve esa rama de la función.
- [x] 1.2 Revisar `eventos/100384996-100383627-DDLARTASI_ONSELECTITEM.js`: si repite la misma
      comparación de texto o el mismo patrón de lectura de diferencia, aplicar ahí el mismo criterio
      numérico (`DIFERENCIA_NUM`, tolerancia `0.01`).

## 2. Implementación en llamada_cob_paq (100384995)

- [x] 2.1 Editar `eventos/100384995-10038942-CONTROL_FORM_10038942_CLICK.js`: convertir
      `obtenerDiferenciaTotal()` en `async`, reemplazando `Number($("#hidDiferencia").val() || 0)`
      por una consulta directa a `PROC_GET_TOTALES_ART_COB_LLAM` (`await WebserviceJKMT.Ejecutar(...)`)
      leyendo `DIFERENCIA_NUM` de la respuesta.
- [x] 2.2 Convertir `tieneDiferenciaEnCero()` en `async` (`await obtenerDiferenciaTotal()`) y
      actualizar su único caller (línea 27, dentro de la IIFE `async function() {...}`) para usar
      `await tieneDiferenciaEnCero()`.
- [x] 2.3 Buscar otros usos de `obtenerDiferenciaTotal`/`tieneDiferenciaEnCero` dentro de
      `eventos/` del formulario `100384995-llamada_cob_paq` y actualizarlos si asumen la firma
      síncrona anterior.

## 3. Recompilación y verificación en frío

- [x] 3.1 Ejecutar `compilar_y_previsualizar` para `100384996-llamada_art` y para
      `100384995-llamada_cob_paq` después de editar sus eventos.
- [x] 3.2 Releer en frío los archivos `eventos/*.js` editados (no confiar en el estado previo de la
      conversación) para confirmar que el código nuevo quedó persistido tras compilar.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Crear/actualizar `playwright/specs/llamada_art.spec.js`: caso sin diferencia (permite
      convertir PreServicio a Servicio) y caso con diferencia (bloquea con el mensaje "Existe una
      diferencia de montos entre las Coberturas y los Artículos"), incluyendo una variante con
      formato de moneda distinto en `#lblDiferencia` para confirmar que no afecta el resultado.
- [x] 4.2 Crear/actualizar `playwright/specs/llamada_cob_paq.spec.js`: mismos dos casos (sin
      diferencia / con diferencia), incluyendo un caso donde `#hidDiferencia` queda desactualizado
      antes del click para confirmar que la validación re-consulta `PROC_GET_TOTALES_ART_COB_LLAM` en
      vez de leer el hidden cacheado.

## 5. Verificación manual

- [x] 5.1 Con el desarrollador, ejercitar manualmente en la instancia real un caso de conversión con
      diferencia y otro sin diferencia en ambos formularios, confirmando el mensaje mostrado y que la
      conversión efectivamente se bloquea/permite (captura o descripción explícita de lo visto).
