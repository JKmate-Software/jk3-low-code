## 1. Implementación

- [x] 1.1 Editar `eventos/1002011628-100202295-GRILLA_DET_ASIENTOS_ONPINTARCELDA.js`: en las 4
  ramas CUENTA/PROVEEDOR/EMPLEADO/CLIENTE, reemplazar la llamada a
  `getDescripcionCodCuenta/Proveedor/Empleado/Cliente` por la lectura directa de
  `data[fila].<CAMPO>`. Verificar releyendo el archivo que ninguna de las 4 ramas invoca ya
  `WebserviceJKMT.Ejecutar`.
- [x] 1.2 Confirmar que `eventos/1002011628-FORM_SCRIPTS.js` (`getDescripcionCodCuenta/Proveedor/
  Empleado/Cliente`, `completarGrillaDetAsientos`) y los eventos `CLICKBUSCAR` de esas 4 columnas
  quedan sin modificar — es edición de un evento ya existente, no requiere ninguna tool MCP
  estructural. Nota: aunque no cambia `form.json`/`form.html`, se corrió igual
  `compilar_y_previsualizar` (memoria `feedback-evento-js-requiere-compilar`: el runtime sirve el JS
  empaquetado de la última compilación, no el `.js` fuente en crudo) — `exitoso: true`.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Crear/actualizar `playwright/specs/ingreso_asientos.spec.js` con un caso que agregue
  varias filas sucesivas a `GRILLA_DET_ASIENTOS` con CUENTA/PROVEEDOR/EMPLEADO/CLIENTE cargados y
  verifique, interceptando las llamadas de red, que no se dispara ningún `WebserviceJKMT.Ejecutar`
  hacia `getDescripcionCod*` durante el repintado de filas ya existentes. Corrido 2 veces
  consecutivas contra DESARROLLO vía `npm test -- specs/ingreso_asientos.spec.js`: pasa de forma
  estable. Nota: el alta de fila se dispara llamando directo a
  `FuncionesGrillas.agregarFilaInline` en vez de por el botón "Agregar" + "Guardar" real — el botón
  depende de `FuncionesGrillas.guardarFilaGrilla`, que en esta instancia tira una excepción interna
  de DataTables (`removeChild`/"moved in a blur event handler") bajo automatización headless,
  ajena a este change (no toca nada de esa cadena). El resto del escenario (selección real vía los
  4 browsers, aserción sobre llamadas de red) es fiel al flujo real.
- [x] 2.2 Agregar al mismo spec un caso de regresión que abra un asiento existente y confirme que
  `CUENTA`/`PROVEEDOR`/`EMPLEADO`/`CLIENTE` siguen mostrándose correctamente (cubre
  `completarGrillaDetAsientos` sin cambios) y que seleccionar un valor vía browser
  (`CLICKBUSCAR`) sigue guardando código y descripción juntos en la fila. Confirmado además con
  datos reales de DESARROLLO que `getDescripcionCodProveedor` devuelve `RAZON_SOCIAL` con formato
  `"<nombre> | <especialidad> | COD: <código>"` (no el nombre "pelado" que sí expone el browser de
  búsqueda) — ajustado el valor esperado del test a ese formato real.

## 3. Testing con Claude in Chrome

- [~] 3.1 Contra una instancia real, reproducir el escenario original (cargar ~10+ filas
  sucesivas en `GRILLA_DET_ASIENTOS`) antes y después del fix, y confirmar de forma visual que el
  tiempo de alta de cada fila nueva ya no crece — complementa el spec de Playwright, no lo
  reemplaza; requiere confirmación del desarrollador (captura o descripción explícita de lo
  observado). No completada: no hay tool de "Claude in Chrome" disponible en esta sesión para
  manejar un navegador real (solo se pudo abrir/capturar el diseñador, sin interacción), y al
  intentar probarlo manualmente el desarrollador encontró un error no relacionado al guardar la
  cabecera del asiento (`PROC_VALIDAR_FECHA_ASIENTO` no existe en la base de DESARROLLO — bug
  preexistente en `eventos/1002011628-FORM_ONBEFOREINSERTRECORD.js`/`FORM_ONBEFOREUPDATERECORD.js`,
  ajeno a este change) y decidió no continuar la prueba manual. La cobertura de la sección 2
  (Playwright) queda como única verificación de este change.
