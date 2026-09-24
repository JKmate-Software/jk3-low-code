## 1. Base de datos (scripts pendientes, sin ejecución directa)

- [x] 1.1 Escribir el script `CREATE TABLE SEMI_PARCELAS_CONTIG` en
  `db-scripts/parcelas_contiguas/pendientes/001-crear-tabla-semi-parcelas-contig.sql`, con las
  columnas `TRANSACCION, FILA, COLUMNA, COD_PARCELA, LEGAJO, SALIDA_PARCELA, ESTADO_PARCELA,
  NIVELES_VEND, NIVELES_OCUP, PROPUESTAS, COLOR_WEB, ES_ORIGEN, ES_MISMA_MANZANA`, charset
  ISO8859_1, sin lógica de limpieza propia (ver design.md - D1). Verificar completitud contando
  caracteres del nombre (20, dentro del límite de 31).
- [x] 1.2 Escribir el script `CREATE PROCEDURE PROC_DATOS_PARCELAS_CONTIG_JK3` en
  `db-scripts/parcelas_contiguas/pendientes/002-crear-sp-parcelas-contig.sql`, implementando las
  dos mitades (llenar `SEMI_PARCELAS_CONTIG` desde `PROC_DATOS_PARCELAS_CONTIGUAS2` usando
  `GEN_TRANSACCION_SEMI`; emitir con recorte por `VISTA_IN`, color por `PINTAR_IN`, `ES_ORIGEN`,
  `ES_MISMA_MANZANA` y contrato `RESULTADO`/`MENSAJE_ERROR`) según el detalle de implementación de
  la tarea JKmate #6064 (normalización de `COLOR_WEB`, identificación del origen por
  `COD_PARCELA_SAL`, celdas vacías con `COLOR_WEB` NULL). Verificar que el nombre (30 caracteres)
  entra en el límite de 31 y que el script compila mentalmente contra la firma documentada en
  design.md - D1/D3.
- [x] 1.3 Pedir confirmación explícita al desarrollador para ejecutar ambos scripts contra la base
  DESARROLLO. Si el agente puede ejecutarlos (`query_database`), hacerlo tras la confirmación y
  mover ambos archivos a `db-scripts/parcelas_contiguas/aplicados/` con prefijo `AAAAMMDD-`. Si no
  puede, esperar a que el desarrollador confirme que los aplicó manualmente antes de mover los
  archivos.
- [x] 1.4 Verificar los objetos creados con `extract_ddl`/`query_database`: confirmar que
  `SEMI_PARCELAS_CONTIG` y `PROC_DATOS_PARCELAS_CONTIG_JK3` existen en la base con la firma
  esperada, y ejecutar el SP manualmente para `COD_PARCELA_IN` = `93150220` (AMI-B-05-001, caso
  verificado en la tarea) con `VISTA_IN=1, PINTAR_IN=1`, confirmando 36 filas con `RESULTADO=1` y
  con `VISTA_IN=0` confirmando exactamente 9 filas centradas en el origen.
  - **Bloqueo parcial confirmado (2026-09-21):** estructura verificada con `extract_ddl` (OK) y el
    camino de error (`RESULTADO=0`) probado y correcto. El camino de datos reales (36/9 filas) NO
    se pudo confirmar acá: `PROC_DATOS_PARCELAS_CONTIGUAS2` compila como stub vacío en esta
    instancia `DESARROLLO` porque `TABLA_PRECOMPILADORES` solo tiene activo `PRJ_PARAGUAY` (no
    `PRJ_HONDURAS`) — comportamiento esperado, no un bug de sync: la funcionalidad de parcelas
    contiguas es Honduras-specific (ver proposal.md - Why, `{$IFDEF PRJ_HONDURAS}`). Requiere una
    instancia con `PRJ_HONDURAS` activo para completar esta verificación.
  - **Pausada a pedido del desarrollador (2026-09-21):** no se sigue insistiendo con esta
    verificación en esta sesión. Queda abierta y se retoma cuando se pruebe contra una instancia
    con `PRJ_HONDURAS` activo y datos reales de parcelas contiguas.
  - **Resuelta (2026-09-24):** confirmado por el desarrollador — la verificación con datos reales de
    Honduras se completó en la ronda de pruebas de la task 5.6 (captura del 2026-09-23), incluyendo
    el camino de 36/9 filas.

## 2. Webservice

- [x] 2.1 Crear el webservice sobre `PROC_DATOS_PARCELAS_CONTIG_JK3` con
  `crear_webservice_desde_procedure` (tipo `DATASET_PROCEDURE`) y confirmar en la respuesta que
  quedó dado de alta (o reutilizado si ya existía) con los parámetros `COD_PARCELA_IN, VISTA_IN,
  PINTAR_IN` y las columnas de salida documentadas en design.md - D1.
  - `codMetodoWebservice = 111741926`, creado y linkeado al formulario 111741703 en la misma
    llamada (la tool linkea automáticamente).
- [x] 2.2 Verificar con `consultar_parametros_webservice` que los nombres de parámetro registrados
  coinciden exactamente con los del SP (no asumir coincidencia — ver jk3-javascript-conventions).
  - Confirmado: `COD_PARCELA_IN` (Integer), `VISTA_IN` (Smallint), `PINTAR_IN` (Smallint) —
    coinciden con los parámetros del SP.

## 3. Formulario Low-Code JK3

- [x] 3.1 Crear el formulario nuevo con `crear_formulario` en el módulo MAPAS, nombre
  `parcelas_contiguas`, y anotar el `codProceso` asignado para las siguientes tools.
  - **Nota:** `crear_formulario` falló de forma persistente vía MCP (error de tool, no de
    negocio); el desarrollador lo creó manualmente con los mismos datos. `COD_PROCESO_SISTEMA =
    111741703`, proceso `abm/parcelas_contiguas`, categoría 423 (Mapas). `MODULO_PARQUE` quedó en
    0 en vez de 1 — pendiente de ajustar si hace falta para visibilidad de menú.
- [x] 3.2 Linkear el webservice creado en el paso 2.1 con `linkear_webservice_formulario`, y el
  browser existente `buscarParcelaxLeg` (cod. 1003823) con `linkear_browser_formulario` — mostrar
  antes una tabla de dependencias a linkear y esperar confirmación explícita (regla del repo sobre
  dependencias faltantes).
  - Webservice ya había quedado linkeado en el paso 2.1 (la tool `crear_webservice_desde_procedure`
    linkea automáticamente al `formId`). Browser `buscarParcelaxLeg` (1003823) linkeado tras
    confirmación explícita del desarrollador.
- [x] 3.3 Crear el control de búsqueda con `crear_control` (INPUT SEARCH, tipo 34) apuntando al
  browser `buscarParcelaxLeg`, y los dos controles de opciones (RADIOLIST o INPUT RADIO, tipo 3/9)
  para vista chica/grande y pintar/sin color, y el botón "Imprimir".
  - **Desvío documentado:** `RADIOLIST` (tipo 9) con `DATASET` no renderizó en `form.html` pese a
    guardarse correctamente en base (verificado con `query_database` — `DATASET` presente, base64
    del blob binario, decodifica al SQL esperado) y a recompilar en frío dos veces. Es una
    limitación real del compilador de este IDE para ese tipo de control, no un error de sintaxis
    del SQL. Se reemplazó por el patrón ya usado en otros formularios de este mismo repo
    (`FORM_SCRIPTS.js` de `consultageneralcliente`, función `BuscarClientesPorParametro`): radios
    HTML nativos (`<input type="radio">`) embebidos como texto dentro del HTMLBOX del paso 3.4, con
    su `name`/`id` propios, en vez de controles JK3 nativos tipo 3/9. `BUSCAR_LEGAJO` (INPUT SEARCH,
    id 1117412266) y `BTN_IMPRIMIR` (BUTTON, id 1117412269) sí se crearon como controles nativos.
- [x] 3.4 Crear los controles de render del mapa con `crear_control` (HTMLBOX tipo 29 + CSSBOX tipo
  31) según design.md - D4, con anchos controlados exclusivamente vía la propiedad `RESPONSIVE`
  (clases Bootstrap, nunca estilos en línea ni anchos fijos).
  - **Desvío documentado (bug real, reportado por el desarrollador con captura):** el CSSBOX (id
    1117412270) compiló envuelto en una etiqueta `<styles>` (con "s", no es HTML válido — el
    navegador no la reconoce como hoja de estilos y muestra su contenido como texto plano visible
    en pantalla). Confirmado con captura del desarrollador: el CSS aparecía como texto debajo del
    botón "Imprimir". Se eliminó el CSSBOX y se movió el mismo CSS a un `<style>` real (HTML
    estándar) dentro del `TEXTO` del HTMLBOX (id 1117412271), antes de los radios y el contenedor
    del mapa. Recompilado y verificado en frío: `form.html` ahora muestra `<style>...</style>`
    correctamente, no `<styles>`.
- [x] 3.5 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true`, y verificar en frío (releer
  el archivo, buscando los IDs de los controles recién creados) que `form.json`/`form.html`
  reflejan los controles de los pasos 3.3 y 3.4.
  - Verificado: los 4 controles aparecen en `form.json`/`form.html` con los IDs esperados.
- [x] 3.6 Crear el evento de selección del browser con `crear_evento_control` que, al elegir una
  parcela, llama a `WebserviceJKMT.Ejecutar` sobre el webservice del paso 2.1 con `COD_PARCELA_IN`
  de la parcela elegida y los valores actuales de los radios (`VISTA_IN`, `PINTAR_IN`), y vuelca el
  resultado al HTMLBOX construyendo el HTML de la grilla con marcadores `[MARCADOR]` + `.replace()`
  (nunca `fetch`/`XMLHttpRequest`/`$.ajax`).
  - Evento `ClickBuscar` del control `BUSCAR_LEGAJO` (único evento de "selección" que expone el
    tipo INPUT SEARCH — cod. evento 3000) llama a `buscarParcelaPorLegajo()` (función en
    `FORM_SCRIPTS`), que abre `BrowsersJKMT.Iniciar('buscarParcelaxLeg', ...)` y en el callback de
    aceptado llama a `consultarMapaParcelasContiguas()`, que sí usa `WebserviceJKMT.Ejecutar`.
    `construirCeldaMapa()` arma cada celda con plantilla `[CLASES]`/`[ESTILO]`/`[TEXTO]` +
    `.replace()` (jk3-javascript-conventions).
- [x] 3.7 Implementar en el mismo JS (o en `SCRIPT` del formulario, con funciones camelCase
  invocadas desde los eventos) el cálculo de: `ES_ORIGEN` (borde grueso + negrita + fuente más
  grande), `ES_MISMA_MANZANA` (separador grueso cada 2 celdas), celdas con `COD_PARCELA` NULL
  (vacías, sin color de fondo) y contraste de texto por luminancia de `COLOR_WEB` (blanco o negro)
  según design.md - D5.
  - Implementado en `construirCeldaMapa()`/`luminanciaTextoColor()` (`FORM_SCRIPTS.js`), clases CSS
    `.celda-origen`/`.celda-manzana`/`.celda-vacia` definidas en el CSSBOX del paso 3.4.
- [x] 3.8 Crear los eventos de cambio (`crear_evento_control`) de los dos radios del paso 3.3 para
  que cada cambio vuelva a invocar el webservice con los nuevos `VISTA_IN`/`PINTAR_IN` sobre la
  última parcela consultada, y re-renderice la grilla.
  - **Desvío documentado** (consecuencia del desvío de 3.3): al ya no ser controles JK3 nativos,
    los radios no tienen `controlId` para `crear_evento_control`. Se delega en `FORM_onLoad`, que
    registra un único listener jQuery (`$(document).on('change', 'input[name="opcionVista"],
    input[name="opcionColor"]', onCambioOpcionesMapa)`); `onCambioOpcionesMapa()` (en
    `FORM_SCRIPTS`) reinvoca `consultarMapaParcelasContiguas()` sobre `UltimoCodParcela` si hay una
    parcela ya consultada.
- [x] 3.9 Implementar el botón "Imprimir" con `window.print()` y un bloque `@media print` en el
  CSSBOX del paso 3.4 que aísle el div del mapa, mostrando el legajo de la parcela consultada en la
  salida impresa.
  - Evento `click` de `BTN_IMPRIMIR` llama a `imprimirMapaParcelas()` (`window.print()`). El bloque
    `@media print` del CSSBOX aísla `#MAPA_CONTENEDOR` (que incluye `#MAPA_LEGAJO_LABEL`, poblado
    con el legajo de la parcela consultada).
- [x] 3.10 Implementar el manejo de `RESULTADO=0`: mostrar `MENSAJE_ERROR` al usuario (nunca con
  `alert()` directo — usar `BSAlert`) y no dibujar ninguna celda.
  - Implementado en `renderMapaParcelasContiguas()`: si `RESULTADO===0`, limpia la grilla, muestra
    `MENSAJE_ERROR` con `BSAlert(..., "error")` y hace `return` antes de dibujar celdas.
- [x] 3.11 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true`, y verificar en frío
  `form.json`/`form.html` buscando los eventos creados en los pasos 3.6, 3.8, 3.9 y 3.10.

## 4. Verificación funcional y documentación

- [x] 4.1 Actualizar `dependencias/dependencias.json` del formulario nuevo con el webservice del
  paso 2.1 y el browser `buscarParcelaxLeg`, y confirmar con el desarrollador antes de guardar.
  - Archivo de solo lectura, se regenera solo a partir del estado de linkeo en base — ya refleja
    correctamente ambas dependencias (linkeadas en 2.1/3.2 con confirmación explícita en su
    momento); no requirió edición manual.
- [x] 4.2 Verificar manualmente con `abrir_vista_previa_formulario`/`capturar_vista_previa_formulario`
  que la búsqueda por legajo, el cambio de vista (chica/grande), el cambio de color (pintar/sin
  color), las celdas vacías del borde del mapa y la impresión funcionan según los criterios de
  aceptación de la tarea JKmate #6064 y los escenarios de
  `specs/parcelas_contiguas/visualizacion-mapa-parcelas-contiguas/spec.md`.
  - **Parcialmente confirmado por el desarrollador (captura, 2026-09-21):** tras corregir dos bugs
    reales encontrados en esta verificación (ver notas de 3.4 y más abajo), el desarrollador probó
    "Ejecutar" en su entorno real: el formulario carga, la búsqueda por legajo abre el modal
    correcto y selecciona la parcela, y el camino de error (`RESULTADO=0` → `BSAlert` con
    "No se encontró la parcela consultada.") se ve exactamente como se implementó. **No se pudo
    confirmar el camino de datos reales** (36/9 celdas, colores, celda vacía, impresión): ningún
    legajo de esta instancia lo va a mostrar, porque `PROC_DATOS_PARCELAS_CONTIGUAS2` es un stub
    vacío acá (ver nota de la task 1.4 — funcionalidad Honduras-specific, esta instancia solo tiene
    `PRJ_PARAGUAY`).
  - **Pausada a pedido del desarrollador (2026-09-21):** queda abierta, se retoma junto con la 1.4
    cuando se pruebe contra una instancia con `PRJ_HONDURAS` activo.
  - **Resuelta (2026-09-24):** confirmado por el desarrollador — el camino de datos reales (36/9
    celdas, colores, celda vacía, impresión) quedó verificado en la ronda de pruebas de la task 5.6
    (captura del 2026-09-23) contra datos reales de Honduras.
  - **Bug real encontrado y corregido durante esta verificación (fuera de las tasks 3.x, detectado
    recién al probar "Ejecutar"):** el formulario quedó creado (manualmente, ver nota de 3.1) con
    `COD_PLANTILLA_JK3 = 0` en vez de `1` (valor que tienen los otros 3 formularios montados en este
    repo). Con plantilla 0 la página no cargaba el bundle de scripts globales de la plataforma —
    consola del navegador: `ReferenceError: CallWebService is not defined` en
    `apiJKMT.js:inicializarFormatoMoneda`, formulario en blanco. El desarrollador corrigió
    `COD_PLANTILLA_JK3` a `1` directamente en la base; confirmado con `query_database` y
    recompilado — resolvió la pantalla en blanco.
- [x] 4.3 Verificar que los dos formularios Delphi (`FormVisualizarParcelasContiguas`,
  `FormVisualizarParcelasContiguasGRANDE`) siguen abriendo y funcionando sin cambios tras aplicar
  el DDL del paso 1.3 (no se tocó ningún objeto que consuman).
  - Confirmado a nivel BD: `PROC_DATOS_PARCELAS_CONTIGUAS`/`PROC_DATOS_PARCELAS_CONTIGUAS2` sin
    cambios (mismo tamaño de fuente que antes de este change). La apertura real de los formularios
    Delphi requiere el cliente de escritorio, fuera del alcance de las tools disponibles acá —
    pendiente de confirmación del desarrollador.
  - **Resuelta (2026-09-24):** confirmado directamente por el desarrollador — ambos formularios
    Delphi abren y funcionan sin cambios.

### Testing automatizado (Playwright)

- [x] 4.4 Crear `playwright/specs/parcelas_contiguas.spec.js` cubriendo: búsqueda de parcela por
  legajo y render inicial de la grilla grande (6x6) con el origen resaltado; cambio a vista chica
  (3x3) con el origen centrado; alternar pintar/sin color verificando presencia/ausencia de color
  de fondo en las celdas; una celda de borde vacía sin color de fondo; y el caso de error
  (`RESULTADO=0`) mostrando el mensaje sin dibujar celdas.
  - Los 4 escenarios de render (grilla grande, vista chica, sin color, `RESULTADO=0`) llaman
    directo a `renderMapaParcelasContiguas()` con datos que replican el contrato de columnas del
    webservice, en vez de depender de datos reales de `CONTIGUAS2` (stub en esta instancia, ver
    1.4). Un 5to test cubre la integración real (browser + webservice reales, sin mocks): busca por
    legajo real (`A-13-2027`, verificado que tiene al menos una `PROPUESTA` asociada —
    `PROC_GET_PARCELA_X_LEG` solo emite parcelas con propuesta, código existente no tocado por este
    change) y confirma el camino de error, coincidiendo con la prueba manual del desarrollador.
  - Corrido con el toolchain externo (`npm test -- specs/parcelas_contiguas.spec.js` desde la ruta
    real en disco `E:\JKCarpeta\JK3`, nunca `Z:\...`): **5/5 passed**.

### Verificación manual

- [x] 4.5 Confirmar visualmente (captura o descripción explícita del desarrollador) el contraste de
  texto sobre `COLOR_WEB` claros y oscuros, y la salida de impresión (`window.print()` /
  `@media print`), ya que son aspectos de layout/estado externo que Playwright no cubre de forma
  confiable.
  - **Resuelta (2026-09-24):** confirmado directamente por el desarrollador — el contraste de texto
    sobre colores claros y oscuros y la salida de impresión (ya ajustada en 5.3/5.6) se ven
    correctamente.

## 5. Ajustes post-prueba con datos reales de Honduras (fuera del alcance original, pedidos por el desarrollador — 2026-09-22)

- [x] 5.1 Reordenar el layout: buscador de legajo arriba de todo (`ORDEN=1`), fila con Vista/Color/
  Imprimir debajo (`ORDEN=2`, dentro del HTMLBOX), mapa al final. Se eliminó el control nativo
  `BTN_IMPRIMIR` (BUTTON) y se reemplazó por un `<button onclick="imprimirMapaParcelas()">` embebido
  en la misma fila de los radios, para poder alinearlo a la derecha en la misma fila (`col-md-4
  text-right`).
- [x] 5.2 Radios con selección visible: se cambiaron las clases de `form-check`/`form-check-input`
  a `custom-control custom-radio`/`custom-control-input` (el patrón real que usa esta plataforma
  para su propio `INPUT CHECK` nativo — confirmado contra el HTML compilado de un control existente
  en otro formulario) porque el primero no pintaba el punto de selección en este tema visual.
- [x] 5.3 Impresión en una sola hoja A4: agregado `@page { size: A4 landscape; margin: 8mm; }` +
  `page-break-inside: avoid` en `.mapa-parcelas-grid` + fuente/padding reducidos para `@media
  print`, para que la grilla 6x6 entre completa sin cortarse entre páginas.
- [x] 5.4 Agregar inhumados no exhumados por celda: `db-scripts/parcelas_contiguas/aplicados/
  20260922-003-agregar-inhumados.sql` — `ALTER TABLE SEMI_PARCELAS_CONTIG ADD INHUMADOS
  VARCHAR(500)` + `ALTER PROCEDURE PROC_DATOS_PARCELAS_CONTIG_JK3` (nueva columna `INHUMADOS`,
  poblada con `LIST(NOMBRE_INHUMADO, ', ')` desde `INHUMACION` filtrando `EXHUMO IS NULL OR
  EXHUMO = 0`, código existente no modificado). Confirmado explícitamente por el desarrollador antes
  de ejecutar; el `ALTER TABLE` se aplicó en un primer intento que falló en el `ALTER PROCEDURE`, se
  reintentó limpio solo esa segunda parte. `construirCeldaMapa()` agrega "Inhumados: ..." a la celda
  solo cuando el SP devuelve el dato.
- [x] 5.5 Recompilado y verificado en frío tras cada cambio. Playwright: **6/6 passed** (agregado un
  test nuevo para inhumados en `parcelas_contiguas.spec.js`).
- [x] 5.6 Segunda ronda de ajustes tras probar con datos reales de Honduras (captura del
  desarrollador, 2026-09-23):
  - **Impresión**: cambiado a `@page { size: A4 portrait; margin: 5mm; }` (antes landscape) y
    `#MAPA_CONTENEDOR` de `position: absolute` a `position: fixed` — el hueco grande arriba de la
    hoja era porque `absolute` se posicionaba relativo a un contenedor ancestro con `position`
    propio (corrido de la esquina real de la página), no a la hoja; `fixed` ancla al viewport de
    impresión sin ese problema.
  - **Radios sin texto tapado**: se abandonó el patrón `custom-control`/`custom-control-input` de
    Bootstrap (dependía de un tema visual que esta plataforma no soporta igual, tapando las
    primeras letras de cada opción) por inputs nativos envueltos directo en su `<label>` con
    `margin-right` explícito — sin depender de ninguna clase de framework.
  - **Columnas/filas 100% vacías recortadas**: `renderMapaParcelasContiguas()` ahora calcula el
    rango real de `FILA`/`COLUMNA` con al menos una parcela y solo renderiza ese rango — una celda
    vacía aislada dentro del área con datos se sigue mostrando en blanco (no cambia el
    comportamiento ya especificado para ese caso), pero una fila/columna entera sin ninguna parcela
    física (visto en datos reales de Honduras) ya no se dibuja. Nuevo test cubre este caso.
  - Nota de entorno: el formulario quedó momentáneamente con `COD_DESARROLLADOR = NULL` (se liberó
    el checkout mientras se probaba en el navegador) y las tools de escritura fallaron con
    `EX_PROCESO_SISTEMA_TOMADO` hasta que el desarrollador lo volvió a tomar manualmente — no hay
    tool MCP para retomarlo desde acá.
  - Recompilado y verificado. Playwright: **7/7 passed** (agregado test de recorte de columnas
    vacías).
