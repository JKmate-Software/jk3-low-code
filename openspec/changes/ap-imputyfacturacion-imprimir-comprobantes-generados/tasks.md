## 1. Preparación

- [x] 1.1 Leer `JK3-ADA/Forms/1111111704-imputyfacturacion/AGENTS.md` y confirmar que las reglas de
  edición de eventos existentes y de compilación no cambiaron.
- [x] 1.2 Revisar el estado del change en curso `ap-imputyfacturacion-propuesta-y-observacion-comprobante`
  (toca `continuarMovimientoFondoGuardado`, bloque `PROC_UPD_OBSERVACIONES_COMPROB`) y trabajar
  sobre la versión actual de `eventos/1111111704-FORM_SCRIPTS.js`, sin pisar ese bloque.

## 2. Implementación en `eventos/1111111704-FORM_SCRIPTS.js` (evento existente, edición directa del `.js`)

- [x] 2.1 `MostrarReporte` (`:370`): reemplazar el nombre de ventana fijo `"Saldos Valorizados"` del
  `window.open` por un nombre único por invocación (design D4), conservando el string de features.
- [x] 2.2 `ContinuarConReport` (`:433`): agregar el segundo parámetro opcional `comprobantes`
  (`{ FC, NC, ND }`, cada uno `{ COD_TALONARIO, NRO_COMPROBANTE }` o `null`) sin tocar las ramas
  `PRJ_SANTA_ROSA`, `PRJ_PARAGUAY` ni `PRJ_AREVALO` (design D1).
- [x] 2.3 En la rama genérica (`!PRJ_AREVALO`, `:506`): armar la lista ordenada FC → MF (si
  `cod_movimiento_fondo != -1`) → NC → ND y recorrerla, llamando para cada elemento a
  `WebserviceJKMT.Ejecutar("PROC_GET_FORMATO_COMPROBANTE", ..., false)` con los parámetros de la
  tabla de design D2 y `USA_FORMATO_TICKET` según `chkTicket`, y después a `MostrarReporte`.
- [x] 2.4 Ante `RESULTADO == "0"`, guardar `MENSAJE_ERROR` en una lista y seguir con el siguiente
  comprobante, en vez del `BSAlert` + `return` actual. Hacer que `ContinuarConReport` devuelva esa
  lista (`[]` en las ramas de precompilador y cuando no hay errores) (design D3).
- [x] 2.5 `continuarMovimientoFondoGuardado` (llamada de `:2877`): armar `comprobantes` con
  `COD_TALONARIO_FC` + `ds[0].NRO_COMPROBANTE_FAC`, `COD_TALONARIO_NC` + `ds[0].NRO_COMPROBANTE_NC` y
  `COD_TALONARIO_ND` + `ds[0].NRO_COMPROBANTE_ND`, cargando cada entrada solo si hay número. **No**
  usar `NRO_COMPROBANTE_FACTURACION` ni `COD_TALONARIO_FACTURACION`. Pasarlo a `ContinuarConReport`.
- [x] 2.6 Anteponer los mensajes de error devueltos al texto del `BSAlert("El proceso fue realizado
  con éxito", "info", ...)`, sin cambiar su callback (recarga / `CerrarModalImputacion`). Sin
  errores, el texto queda idéntico al actual.
- [x] 2.7 Confirmar que no se usa `fetch`/`XMLHttpRequest`/`$.ajax`: solo `WebserviceJKMT.Ejecutar` y
  `WebapiJKMT.llamada` (la que ya está en `MostrarReporte`).

## 3. Compilación y verificación en frío

- [x] 3.1 Llamar a `compilar_y_previsualizar` y esperar `exitoso: true` antes de continuar.
- [x] 3.2 Releer `form.html` desde disco (lectura fresca) y buscar `ContinuarConReport` y
  `MostrarReporte` para confirmar que el código compilado incluye los cambios de las tasks 2.1-2.6.
  > Resultado (2026-09-22): compilación `exitoso: true`. `form.html` no inlinea el JS de `FORM_SCRIPTS`
  > (`form.json` solo lo referencia por `NOMBRE_FUNCION`), así que la lectura fresca se hizo sobre la
  > proyección VFS de `eventos/1111111704-FORM_SCRIPTS.js` tras compilar: están `contadorVentanasReporte`,
  > la firma `ContinuarConReport(cod_movimiento_fondo, comprobantes)`, `erroresFormato`,
  > `comprobantesCreados` y `mensajeExito`. 2.7: el cambio no agrega red directa; el único `$.ajax`
  > del archivo es preexistente en `subirArchivoSR` (rama `PRJ_SANTA_ROSA`), fuera de alcance.

## 4. Testing automatizado (Playwright)

- [ ] 4.1 Extender `playwright/specs/imputyfacturacion.spec.js` con un `describe` "Impresión de
  comprobantes generados" que invoque `ContinuarConReport(mf, comprobantes)` con `page.evaluate` y sin
  ejecutar una corrida real: interceptar con `page.route` las llamadas a
  `PROC_GET_FORMATO_COMPROBANTE` y `getreportpdf` (respuestas simuladas) y stubear `window.open` para
  registrar URL y nombre de ventana. Casos:
  - FC + MF + NC + ND → 4 aperturas en orden FC, MF, NC, ND, con 4 nombres de ventana distintos.
  - Solo MF (`comprobantes` vacío) → 1 apertura, igual que hoy.
  - MF + ND → orden MF, ND.
  - FC con `RESULTADO = 0` → se abre igual el MF y la función devuelve el `MENSAJE_ERROR` de la FC.
  > Omitido en esta sesión (2026-09-22) por pedido del desarrollador: Playwright no funciona en este entorno.
- [ ] 4.2 Correr el spec con el toolchain externo (ver `playwright/README.md`; nunca `npm install`
  dentro de `playwright/`) y dejar el resultado en la task.

## 5. Verificación manual

Solo para lo que Playwright no cubre: la corrida real contra la base, la generación de PDFs del
servidor de reportes y el bloqueo de popups del navegador. Cada ítem exige confirmación explícita del
desarrollador, preferentemente con captura; si no, con descripción explícita de lo observado.

- [ ] 5.1 Corrida que emite factura: se abren dos ventanas, primero la factura y después el
  movimiento de fondos, cada una con su PDF correcto.
- [ ] 5.2 Imputación contra cuotas ya facturadas (`NRO_COMPROBANTE_FAC` nulo): se abre solo el
  movimiento de fondos y la factura preexistente no se imprime.
- [ ] 5.3 Corrida con NC y/o ND: las notas se abren después del movimiento de fondos, en orden NC, ND.
- [ ] 5.4 Anotar si el navegador bloqueó el segundo popup o los siguientes y con qué configuración de
  popups del sitio se probó (riesgo de design.md).
- [ ] 5.5 Tras aceptar el alert de éxito, el formulario recarga (o cierra el modal si vino de
  `CIRRENDICION`) igual que antes.
