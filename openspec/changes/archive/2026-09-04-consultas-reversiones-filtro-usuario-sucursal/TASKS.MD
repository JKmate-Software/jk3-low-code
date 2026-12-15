## 1. Base de datos

- [x] 1.1 Escribir el script de modificación de `PROC_MOVIMIENTOS_REVERSION` en
  `db-scripts/consultas_reversiones/pendientes/modificar_proc_movimientos_reversion.sql`
  (agregar filtro opcional `(:COD_USUARIO IS NULL OR MF.COD_USUARIO = :COD_USUARIO OR
  MF.COD_USUARIO_CREO = :COD_USUARIO)` y análogo para `COD_SUCURSAL`; agregar outputs
  `SUCURSAL` — vía join `COD_TALONARIO + NRO_COMPROBANTE -> COMPROBANTES.COD_SUCURSAL ->
  SUCURSALES` — y `COD_MOVIMIENTO_FONDO_ORIGINAL` del comprobante revertido) y verificar que el
  script compila mentalmente contra la definición actual del SP (revisar con `extract_ddl` antes
  de escribirlo).
- [x] 1.2 Esperar confirmación explícita del desarrollador para aplicar el script (no ejecutar
  DDL directo). Una vez confirmado y aplicado, mover el archivo a
  `db-scripts/consultas_reversiones/aplicados/` con prefijo de fecha (`AAAAMMDD-modificar_proc_movimientos_reversion.sql`)
  y verificar con `query_database`/`extract_ddl` que la nueva definición del SP quedó activa en
  la base.

## 2. Formulario - filtro opcional de usuario y sucursal

- [x] 2.1 Con `modificar_control`, quitar la validación de obligatoriedad de los campos Usuario y
  Sucursal del formulario `abm/consultas_reversiones` (mantener `fecha_desde`/`fecha_hasta`
  obligatorios) y verificar en frío el `form.json` tras `compilar_y_previsualizar` que el
  atributo de obligatorio quedó solo en los campos de fecha.
- [x] 2.2 Editar `eventos/CONTROL_FORM_1117412096_CLICK.js` (evento ya existente — código JS
  editable directo) para quitar las validaciones `BSAlert()` + `return false` de Usuario y
  Sucursal, y enviar `undefined`/omitir el parámetro al invocar el webservice cuando esos campos
  están vacíos (ver convención de nulos de `WebserviceJKMT.Ejecutar` — nunca `null` explícito).
  Verificar leyendo el archivo `.js` resultante.

## 3. Formulario - columna Sucursal y clave primaria de grilla

- [x] 3.1 Con la tool `crear_columna_grilla`, agregar a `grillita` una columna visible "Sucursal"
  que mapea al nuevo output `SUCURSAL` del webservice, y correr `compilar_y_previsualizar` +
  verificación en frío del `form.json`/`form.html` (buscar la columna nueva por su `ID`).
- [x] 3.2 Con `crear_columna_grilla`, agregar a `grillita` una columna oculta
  `CAMPO=COD_MOVIMIENTO_FONDO` marcada `CLAVE_PRIMARIA`, y verificar en frío tras
  `compilar_y_previsualizar` que `FuncionesGrillas.seleccionado("grillita")` puede resolver la
  fila seleccionada (probar con "Verificación manual" en el paso 5).

## 4. Formulario - botones nuevos

- [x] 4.1 Con `crear_control`, agregar el botón "Imprimir seleccion" al pie del formulario
  `abm/consultas_reversiones` (mismo grupo que los botones "Consultar"/"Imprimir"/"Excel"
  existentes), respetando `RESPONSIVE` con clases Bootstrap para el ancho.
- [x] 4.2 Con `crear_evento_control`, crear el evento de click del botón "Imprimir seleccion":
  toma `FuncionesGrillas.seleccionado("grillita")`, si no hay selección avisa con `BSAlert` y
  corta; si hay selección, invoca `WebserviceJKMT.Ejecutar("PROC_GET_FORMATO_COMPROBANTE",
  { COD_MOVIMIENTO_FONDO: <seleccionado> })` y llama
  `ReporteJKMT.stimulsoft(resultados[0].REPORTE_JK3, JSON.parse(resultados[0].JSON_PARAMETROS), '', false)`
  (mismo patrón que el evento `IMPRIMIR_CLICK` de `100841265-ver_movimientos_fondos` — verificar
  contra el objeto JS realmente cargado en runtime si `ReporteJKMT.stimulsoft` no resuelve).
- [x] 4.3 Con `crear_control`, agregar el botón "Ver movimiento original" al pie del formulario.
- [x] 4.4 Actualizar el evento de click (ya existente — editar el `.js` directo) del botón "Ver
  movimiento original": toma `FuncionesGrillas.seleccionado("grillita")`, si no hay selección
  avisa con `BSAlert` y corta; si hay selección, invoca
  `WebserviceJKMT.Ejecutar("PROC_GET_FORMATO_COMPROBANTE", { COD_MOVIMIENTO_FONDO:
  <COD_MOVIMIENTO_FONDO_ORIGINAL de la fila seleccionada> })` y llama
  `ReporteJKMT.stimulsoft(resultados[0].REPORTE_JK3, JSON.parse(resultados[0].JSON_PARAMETROS), '', false)`
  (mismo patrón que el evento del botón "Imprimir seleccion" — decisión revisada, ver `design.md`
  Decisions; ya no navega a `ver_movimientos_fondos`).
- [x] 4.5 Correr `compilar_y_previsualizar` y verificar en frío en `form.json`/`form.html` que
  ambos controles y sus eventos quedaron persistidos (buscar cada `ID` puntual, no listar el
  árbol completo).

## 5. Testing

### Testing automatizado (Playwright)
- [x] 5.1 Crear/actualizar `playwright/specs/consultas_reversiones.spec.js` cubriendo: consultar
  sin Usuario/Sucursal completos (no bloquea, trae resultados), consultar con Usuario que coincide
  como `COD_USUARIO_CREO` (no solo `COD_USUARIO`), consultar con Sucursal informada (solo esa
  sucursal), la columna "Sucursal" aparece en la grilla, "Imprimir seleccion" sin fila
  seleccionada muestra aviso y no dispara el webservice, "Ver movimiento original" sin fila
  seleccionada muestra aviso.

### Testing con Claude in Chrome (sustituido por E2E Playwright, ver 5.1)
- [x] 5.2 Ejercitar contra una instancia real el flujo completo: seleccionar una fila con
  reversión conocida, hacer clic en "Imprimir seleccion" y confirmar que se abre el reporte
  Stimulsoft de esa reversión puntual (no de todo el listado); hacer clic en "Ver movimiento
  original" y confirmar que se abre el reporte Stimulsoft del movimiento original revertido (no
  una pestaña nueva ni otro formulario).

### Verificación manual
- [x] 5.3 Confirmar visualmente (captura) el layout final del formulario contra el mockup de la
  tarea JKmate #5892 (fila de filtros sin asteriscos en Usuario/Sucursal, dos botones nuevos al
  pie, columna Sucursal en la grilla) — requiere confirmación explícita del desarrollador.
  Confirmado por el desarrollador (2026-09-04): layout coincide y "Ver movimiento original"
  muestra el comprobante original correctamente.
