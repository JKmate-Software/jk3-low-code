## 1. Stored procedure (BD)

- [x] 1.1 Explorar `COMPROBANTES_PROVEEDORES`, `DET_COMPROBANTES_PROV_ASOC` y `TIPOS_COMPROBANTES`
      (`explorar_bd` / `extract_ddl`) para confirmar tipos de dato exactos de `FECHA`,
      `COD_TIPO_COMPROBANTE`, `COD_SUCURSAL`, `COD_USUARIO`, `COD_SECTOR`, `COD_PROVEEDOR`,
      `ESTADO_COMPROBANTE`, `TOTAL` antes de escribir el SQL del procedure.
- [x] 1.2 Redactar el DDL de `PROC_SEL_COMPRAS_DIAS_TRANSC` (solo lectura, parámetros
      `FEC_DESDE`, `FEC_HASTA`, `COD_SUCURSAL` opcional, `COD_PROVEEDOR` opcional; `RETURNS` con
      las 22 columnas del alcance) implementando el anclaje y el cálculo de Dias Transc OC / Dias
      Transc EC descriptos en `design.md` (decisiones 1 y 2).
- [x] 1.3 Mostrar el DDL completo al desarrollador humano y esperar confirmación explícita antes
      de ejecutarlo contra la base (regla de seguridad del proyecto: ningún DDL se ejecuta sin
      esa confirmación).
- [x] 1.4 Crear el procedure en la base tras la confirmación y verificar su existencia con
      `extract_ddl`/`search_objects` releyendo la definición ya creada.
- [x] 1.5 Probar el procedure con `query_database` para al menos un caso de cada escenario de la
      spec: sucursal con OC y un solo origen, OC con más de un origen, sucursal sin OC propia,
      requisición CC/CDE pendiente de OC, Entrada con más de un origen, comprobante sin Entrada
      todavía. (Extendido: también se probó OC con más de una Entrada y Entrada con más de una
      Factura, casos agregados a spec.md/design.md durante la implementación.)

## 2. Webservice

- [x] 2.1 Crear el webservice con `crear_webservice_desde_procedure(formId: 111741696,
      nombreProcedure: "PROC_SEL_COMPRAS_DIAS_TRANSC")` y confirmar que linkea al formulario.
- [x] 2.2 Verificar los parámetros autodetectados con `consultar_parametros_webservice` y
      confirmar que coinciden con `FEC_DESDE`, `FEC_HASTA`, `COD_SUCURSAL`, `COD_PROVEEDOR`.

## 3. Controles del formulario

- [x] 3.1 Crear los filtros `FEC_DESDE_FILTRO`, `FEC_HASTA_FILTRO` (`INPUT DATE2`),
      `CB_SUCURSAL_FILTRO` y `CB_PROVEEDOR_FILTRO` (`SELECT AJAX`, opcionales) con `crear_control`.
      **Resuelto**: el bug de `DATASET` no persistido era por apuntar a una consulta ad-hoc contra
      la tabla en vez de a un procedure existente — con `DATASET: SELECT CODIGO, DESCRIPCION FROM
      PROC_GET_SUCURSALES` / `SELECT COD_PROVEEDOR, RAZON_SOCIAL FROM PROC_GET_PROVEEDORES` (ambos
      procedures ya existentes en la instancia) sí persiste y el control renderiza correctamente
      (`class="selectdataset"`, input de búsqueda `_JKSEARCH` + menú `_JKMENU`).
      **Segundo bug de plataforma encontrado y resuelto con workaround**: el MCP rechaza en
      silencio la reutilización de un `ID` recién liberado por `eliminar_control` en la misma
      sesión (probado 2 veces: la llamada entera, no solo `ID`, se descarta sin error). Por eso los
      controles NO se llaman `FEC_DESDE`/`FEC_HASTA`/`CB_SUCURSAL`/`CB_PROVEEDOR` como decía la
      redacción original de `tasks.md`/`design.md`, sino `FEC_DESDE_FILTRO`/`FEC_HASTA_FILTRO`/
      `CB_SUCURSAL_FILTRO`/`CB_PROVEEDOR_FILTRO` (IDs nunca usados antes en la sesión) — confirmado
      con el desarrollador humano, `spec.md` ya actualizado con los IDs reales.
- [x] 3.2 Crear el botón `btnBuscar` con `crear_control`.
- [x] 3.3 Crear el botón `btnExportar` con `crear_control`.
- [x] 3.4 Crear la grilla `G_COMPRAS_DIAS_TRANSC` con `crear_control` y agregar sus 22 columnas
      (A–K, M–W, sin "Fecha Compromiso Entrega") con `agregar_columna_grilla`, en el orden fijado
      en la spec.

## 4. Eventos

- [x] 4.1 Crear el evento de `btnBuscar` (`crear_evento_control`) que valida `FEC_DESDE_FILTRO`/
      `FEC_HASTA_FILTRO` obligatorios (si falta alguno, `BSAlert()` y no ejecuta el webservice),
      llama a `WebserviceJKMT.Ejecutar()` sobre `PROC_SEL_COMPRAS_DIAS_TRANSC` con los filtros
      cargados (`COD_SUCURSAL`/`COD_PROVEEDOR` se omiten del payload si están vacíos, en vez de
      mandarse como `null` — el backend los rechazaba como `null`), y repuebla
      `G_COMPRAS_DIAS_TRANSC` con `FuncionesGrillas`.
      **Bug encontrado y corregido en el formato de fecha**: `moment($("#FEC_DESDE_FILTRO").val())`
      sin formato de origen (como se pidió inicialmente) interpreta mal el `DD/MM/YYYY` que muestra
      `INPUT DATE2` como `MM/DD/YYYY` (confirmado en navegador con moment 2.9.0: "01/06/2022" →
      "2022-01-06", incorrecto) — corregido a
      `moment($("#FEC_DESDE_FILTRO").val(), "DD/MM/YYYY").format("YYYY-MM-DD")`, confirmado con el
      desarrollador humano.
- [x] 4.2 Crear el evento de `btnExportar` (`crear_evento_control`) que exporta a Excel el
      contenido actual de `G_COMPRAS_DIAS_TRANSC`. Nota: `skills/api/api-grillas.md` (referenciado
      en design.md) no documenta ninguna utilidad de exportación en `FuncionesGrillas` — se usó
      `generateAsExcel(filas)`, la función global real que ya usa el botón de exportar del
      formulario `111741628-saldos_favor_clientes` (`FuncionesGrillas.data(id).filas` +
      `generateAsExcel`).

## 5. Compilación y verificación

- [x] 5.1 Ejecutar `compilar_y_previsualizar(111741696)` y confirmar `exitoso: true` /
      `compiladoExitosamente: true`.
- [x] 5.2 Releer `form.json` en frío y confirmar que `G_COMPRAS_DIAS_TRANSC`, `FEC_DESDE`,
      `FEC_HASTA`, `CB_SUCURSAL`, `CB_PROVEEDOR`, `btnBuscar` y `btnExportar` aparecen con los IDs
      y propiedades esperados. (Se detectó y corrigió una carrera en `ORDEN` por creación paralela
      de controles — verificado con `obtener_estado_formulario` tras el fix, ya que la copia
      montada del archivo quedó unos segundos desactualizada.)
- [x] 5.3 Releer `form.html` en frío y confirmar que cada control renderiza el tag esperado (grid,
      inputs de fecha, selects, botones) y que ninguno quedó como `input type="hidden"`.
- [x] 5.4 Declarar el nuevo webservice en `dependencias/dependencias.json` del formulario (o
      confirmar que `crear_webservice_desde_procedure` ya lo dejó reflejado). Confirmado: ya
      apareció solo, sin acción adicional.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear `playwright/specs/reporte_proveedores.spec.js` cubriendo: búsqueda exitosa solo
      con rango de fechas, validación de fechas obligatorias, filtro por sucursal, filtro por
      proveedor, columnas visibles de la grilla (22, sin Fecha Compromiso Entrega), y exportación
      a Excel con `btnExportar`.
- [ ] 6.2 Ejecutar la suite contra la instancia local y confirmar que los casos pasan.
      4/6 casos pasan (búsqueda por fechas, validación de fechas obligatorias, columnas de la
      grilla, exportación a Excel). Los 2 casos de filtro (sucursal, proveedor) quedan en `skip`,
      pero ya no por el bug de plataforma de 3.1 (resuelto) — es un problema de interacción de
      Playwright con el widget `SELECT AJAX` (`_JKSEARCH`/`_JKMENU`, `js/cControlesAjax.js`): el
      `.type()` sintético de Playwright no dispara el llamado AJAX de búsqueda (confirmado
      inspeccionando el tráfico de red: nunca sale un request a `PROC_GET_SUCURSALES`/
      `PROC_GET_PROVEEDORES` al tipear).
      La task 7.1 (verificación manual) ya confirmó que el reporte funciona correctamente con datos
      reales, incluidos los filtros de fecha — pero no probó puntualmente el tipeo en los combos de
      sucursal/proveedor. **Decisión del desarrollador humano**: dejar esta task abierta como deuda
      técnica conocida en vez de darla por completa — falta investigar por qué Playwright no
      dispara el AJAX del widget `SELECT AJAX` (¿selector de tipeo incorrecto, evento no
      soportado por `.type()`, debounce mayor al esperado?) antes de poder confirmar los 6/6 casos.

## 7. Verificación manual

- [x] 7.1 Verificación manual (con captura) de al menos un caso real de sucursal CC/CDE con OC de
      múltiples orígenes y un caso de sucursal sin OC propia, confirmando que Dias Transc OC y las
      columnas pisadas coinciden con lo esperado en datos reales de la instancia — requiere
      confirmación explícita del desarrollador humano.
      **Confirmado por el desarrollador humano** con capturas propias del formulario real: (1) OC
      `O-0001-00002248` (origen `0-0006-00000979`, sucursal ADMINISTRACION) — `Dias Transc OC = 26`
      (26/05/2022 → 21/06/2022, correcto) y fan-out a sus 2 Entradas (`M-0004-00000076`,
      `M-0004-00000078`) visible como filas separadas. (2) Fila `9-0009-00000061` (sucursal sin OC
      propia) — `Num de Orden` = `Num de Requisic.`, `Usuario Compras` = `Requisitador`,
      `Dias Transc OC = 0`, exactamente la regla de "pisada".
