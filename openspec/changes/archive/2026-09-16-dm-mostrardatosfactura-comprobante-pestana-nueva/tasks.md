## 1. Preparación

- [x] 1.1 Tomar el formulario `abm/mostrardatosfactura` (COD_PROCESO_SISTEMA `1007311530`) para
      desarrollo si no está ya montado, y confirmar (releyendo `AGENTS.md`) que
      `eventos/1007311530-FORM_SCRIPTS.js` es un evento ya existente editable directamente (no
      requiere `crear_evento_formulario`).

## 2. Implementación

- [x] 2.1 En `obtenerReporte(i)`, antes de la llamada a
      `WebserviceJKMT.Ejecutar("PROC_GET_FORMATO_COMPROBANTE", ...)`, agregar
      `let nuevaPestana = window.open('', '_blank');` y pasar `nuevaPestana` como parámetro
      adicional a `mostrarPDF(params, nuevaPestana)`. Verificar leyendo el archivo guardado que la
      apertura ocurre de forma síncrona, antes de cualquier `WebserviceJKMT.Ejecutar`.
- [x] 2.2 Si `PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO == "0"`, cerrar la pestaña recién
      abierta (`nuevaPestana.close();`) antes del `BSAlert(resultados[0].MENSAJE_ERROR)` y el
      `return` existente. Verificar leyendo el archivo que el `close()` queda antes del `return`.
- [x] 2.3 En `mostrarPDF(params, nuevaPestana)`, dentro del callback `completado` de
      `WebapiJKMT.llamada`, reemplazar `$("#framePdf").prop("src", ...)` +
      `$("#modalPdf").modal("show")` por `nuevaPestana.location = ABMForm.webservice + "/" + resultado.URL;`.
      Por convención del repo, no borrar las dos líneas reemplazadas: dejarlas comentadas con una
      marca de fecha (sin firma personal). Verificar leyendo el archivo guardado que la lógica
      activa ya no toca `#framePdf` ni `#modalPdf`, y que las líneas viejas quedaron comentadas en
      vez de eliminadas.
- [x] 2.4 En el callback `error` de `WebapiJKMT.llamada` dentro de `mostrarPDF`, cerrar la pestaña
      abierta (`nuevaPestana.close();`) antes de `BSAlert(error);`, para no dejarla huérfana en
      blanco. Verificar leyendo el archivo que el `close()` está presente en ese callback.

## 3. Compilación y verificación

- [x] 3.1 Llamar a `compilar_y_previsualizar` y esperar `exitoso: true`.
- [x] 3.2 Releer en frío (no reusar una copia previa) `eventos/1007311530-FORM_SCRIPTS.js`
      regenerado y confirmar que `obtenerReporte` y `mostrarPDF` quedaron con el código esperado
      (sin referencias a `#framePdf`/`#modalPdf` fuera de la definición del control).

## 4. Testing (manual)

- [x] 4.1 Dejar constancia de que esta instancia de base de datos (DESARROLLO) no tiene datos de
      facturas para ejercitar el flujo — no se agrega testing automatizado (Playwright) ni se
      carga ningún dato de prueba; la verificación de este change es exclusivamente manual, a
      cargo del desarrollador, cuando haya datos disponibles.
- [x] 4.2 Cuando haya datos disponibles, el desarrollador confirma manualmente (idealmente con
      captura; si no es posible, con descripción explícita de lo visto) que: (a) el click en el
      botón de la columna `LINK` de `GRILLA_FACTURAS` abre una pestaña nueva del navegador con el
      comprobante, (b) la modal `#modalPdf` no se muestra, y (c) el caso de error
      (`PROC_GET_FORMATO_COMPROBANTE` con `RESULTADO == "0"`) sigue mostrando `BSAlert()` sin dejar
      una pestaña en blanco abierta.
