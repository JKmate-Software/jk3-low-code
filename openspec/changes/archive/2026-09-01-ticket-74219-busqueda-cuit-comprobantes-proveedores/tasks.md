## 1. Webservice nuevo

- [x] 1.1 Crear con `crear_webservice_desde_procedure` un webservice `DATASET_PROCEDURE` que
  envuelva `PROC_GET_PROVEEDORES_X_CUIT(CUIT_ENTRA, SOLO_HABILITADOS)` (parámetro
  `SOLO_HABILITADOS` con default `1`) y verificar con `consultar_webservice_por_codigo` /
  `consultar_parametros_webservice` que expone `COD_PROVEEDOR, NOMBRE_COMERCIAL, CUIT,
  RAZON_SOCIAL` y ambos parámetros de entrada.
- [x] 1.2 (No prevista originalmente) El ticket pidió que la búsqueda por CUIT incluya proveedores
  inactivos. Investigado: `modificar_parametro_webservice` (y el resto de las tools de parámetros de
  webservice) no modela ningún "valor por defecto" a nivel de parámetro — ni en la tabla de
  parámetros del webservice ni como `DEFAULT` del parámetro en `PROC_GET_PROVEEDORES_X_CUIT` (se
  verificó `RDB$PROCEDURE_PARAMETERS`/`RDB$PROCEDURE_SOURCE`, ambos sin default). El valor efectivo
  de `SOLO_HABILITADOS` lo fija cada llamada JS explícita, cubierto por las tareas 3.7/3.8. No hay
  ninguna acción de webservice pendiente para esta task.

## 2. Controles nuevos

- [x] 2.1 Con `crear_control`, agregar el checkbox `CHECK_CUIT` dentro del contenedor
  `CONTROL_FORM_100203770` (tab Comprobante), como fila nueva debajo de `CHECK_PROVEEDOR` /
  `PROVEEDOR`; título/etiqueta del checkbox: "Identificación".
- [x] 2.2 Con `crear_control`, agregar el control `CUIT` (`COD_TIPO_CONTROL` 34, con lupa) en la
  misma fila que `CHECK_CUIT`, deshabilitado por defecto (mismo estado inicial que `PROVEEDOR`
  cuando `CHECK_PROVEEDOR` está destildado); título/etiqueta del control: "Buscar por
  identificación".
- [x] 2.3 Compilar con `compilar_y_previsualizar` y, sobre form.html recién generado (lectura en
  frío, buscando el `ID` de `CHECK_CUIT`/`CUIT`), confirmar si el wrapper de `CUIT` recibe también
  la clase `.inputsearch` (hoy es única del wrapper de `PROVEEDOR`) — este dato condiciona el
  scoping de selectores en la tarea 3.2.
- [x] 2.4 (No prevista originalmente) Al compilar, `CHECK_CUIT` terminó compartiendo fila con
  `CHECK_PROVEEDOR`/`PROVEEDOR` (2+8+2=12 columnas) en vez de quedar en una fila propia debajo,
  porque el compilador recompactó el `ORDEN` de los controles existentes al agregar los nuevos.
  Insertar un control `DIV` espaciador (mismo patrón que `CONTROL_FORM_100203789`/`90`/`91` ya
  usados en este contenedor) entre `PROVEEDOR` y `CHECK_CUIT`, con el ancho `RESPONSIVE` necesario
  para forzar el salto de fila — sin estilos en línea ni anchos fijos.

## 3. Eventos

- [x] 3.1 Con `crear_evento_control`, crear `CHECK_CUIT_CHANGE` análogo a `CHECK_PROVEEDOR_CHANGE`
  (`eventos/1002011707-100203783-CHECK_PROVEEDOR_CHANGE.js`): si `CHECK_CUIT` queda tildado,
  habilita `CUIT` y su botón de lupa, destilda y deshabilita `CHECK_PROVEEDOR`/`PROVEEDOR` (y
  limpia `COD_PROVEEDOR`); si queda destildado, deshabilita `CUIT`, limpia su valor y no toca
  `COD_PROVEEDOR` si el filtro activo pasó a ser `CHECK_PROVEEDOR`.
- [x] 3.2 Editar directamente `eventos/1002011707-100203783-CHECK_PROVEEDOR_CHANGE.js` para que,
  simétricamente, destilde y deshabilite `CHECK_CUIT`/`CUIT` al tildar `CHECK_PROVEEDOR`. Si la
  tarea 2.3 confirmó que `.inputsearch` pasó a ser compartida entre `PROVEEDOR` y `CUIT`, cambiar
  el selector `$('.inputsearch :button')` (en este archivo y en el nuevo de 3.1) por uno que apunte
  solo al botón del control correspondiente (p. ej. por el contenedor/`data-COD_PROCESO_SISTEMA_CONTROL`
  de cada fila), para no deshabilitar por error la lupa de la fila que se está habilitando.
- [x] 3.3 Con `crear_evento_control`, crear el evento de resolución automática en `CUIT` (blur o
  Enter, según lo que soporte `COD_TIPO_CONTROL` 34 para este catálogo — confirmar con
  `listar_catalogo_eventos`) que ejecute el webservice de la tarea 1.1 con
  `CUIT_ENTRA = $("#CUIT").val()` y `SOLO_HABILITADOS = 1`, y resuelva:
  - 1 resultado: `$("#PROVEEDOR").val(RAZON_SOCIAL)` y `COD_PROVEEDOR = resultado.COD_PROVEEDOR`
    (mismo efecto que el callback de `PROVEEDOR_CLICKBUSCAR`).
  - 0 resultados: `BSAlert` avisando que no se encontró ningún proveedor con ese CUIT.
  - más de 1 resultado: `BrowsersJKMT.Iniciar('getProveedoresXCuit', {CUIT_ENTRA: ..., SOLO_HABILITADOS: 1}, callback)`
    con el mismo callback de autocompletado que el caso de 1 resultado.
- [x] 3.4 Con `crear_evento_control`, crear `CUIT_CLICKBUSCAR` análogo a
  `eventos/1002011707-100203771-PROVEEDOR_CLICKBUSCAR.js`, abriendo
  `BrowsersJKMT.Iniciar('getProveedoresXCuit', {CUIT_ENTRA: $("#CUIT").val(), SOLO_HABILITADOS: 1}, callback)`
  con el mismo callback de autocompletado (completa `PROVEEDOR` y `COD_PROVEEDOR`).
- [x] 3.5 (No prevista originalmente) `eventos/1002011707-100203817-FILTRAR_CLICK.js` solo leía
  `COD_PROVEEDOR` cuando `CHECK_PROVEEDOR` estaba tildado, por lo que el proveedor resuelto vía
  `CHECK_CUIT` nunca llegaba a `COD_PROVEEDOR_ENTRA` en `getComprobanteProveedorXFiltrado`,
  incumpliendo el requirement "El filtro final de comprobantes no cambia". Corregido agregando
  `|| $("#CHECK_CUIT").is(":checked")` a esa condición (confirmado con el desarrollador antes de
  aplicar, por ser un cambio fuera del alcance literal de esta lista de tasks).
- [x] 3.6 (No prevista originalmente) Con `crear_evento_control`, crear `CUIT_CLICKLIMPIAR`
  análogo a `eventos/1002011707-100203771-PROVEEDOR_CLICKLIMPIAR.js`: limpia `CUIT`, `PROVEEDOR` y
  `COD_PROVEEDOR`.
- [x] 3.7 (No prevista originalmente) Editar directamente el `.js` del evento de blur/Enter en
  `CUIT` (creado en la tarea 3.3) para que envíe `SOLO_HABILITADOS: 0` en vez de `1` al ejecutar el
  webservice. También se corrigió, en el mismo archivo, la llamada anidada a
  `BrowsersJKMT.Iniciar('getProveedoresXCuit', ...)` del caso "más de 1 resultado" (seguía en `1`),
  ya que dejarla en `1` habría excluido proveedores inactivos de esa lista pese a que el requirement
  "Proveedor inactivo encontrado por CUIT" y "Búsqueda manual por CUIT vía lupa" del spec exigen
  `SOLO_HABILITADOS = 0` en todo llamado al browser `getProveedoresXCuit`.
- [x] 3.8 (No prevista originalmente) Editar directamente el `.js` del evento `CUIT_CLICKBUSCAR`
  (creado en la tarea 3.4) para que envíe `SOLO_HABILITADOS: 0` en vez de `1` al abrir el browser
  `getProveedoresXCuit`.

## 4. Compilación y verificación estructural

- [x] 4.1 Ejecutar `compilar_y_previsualizar` tras completar las secciones 1–3 y confirmar
  `exitoso: true`.
- [x] 4.2 Releer en frío `form.json`/`form.html` (buscando puntualmente los IDs de `CHECK_CUIT`,
  `CUIT` y sus eventos, sin listar el árbol completo) y verificar que el control, el checkbox y
  los cuatro eventos (3.1–3.4) quedaron reflejados.
- [x] 4.3 (No prevista originalmente) Ejecutar `compilar_y_previsualizar` tras completar 2.4 y 3.6,
  confirmar `exitoso: true`, y releer en frío `form.json`/`form.html` para verificar el control
  espaciador y el evento `CUIT_CLICKLIMPIAR`.

## 5. Dependencias del formulario

- [x] 5.1 Mostrar al desarrollador una tabla con las dependencias detectadas a linkear (webservice
  nuevo de la tarea 1.1, y el browser `getProveedoresXCuit` — `COD_FORMULARIO_BROWSER` 100201010)
  y pedir confirmación explícita antes de linkear.
- [x] 5.2 Tras la confirmación, linkear con `linkear_webservice_formulario` y
  `linkear_browser_formulario`, y verificar con `listar_webservices_del_formulario` /
  `listar_browsers_del_formulario` que ambos quedaron declarados en
  `dependencias/dependencias.json`.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear `playwright/specs/ver_comprobantes_proveedores.spec.js` (no existe todavía un spec
  para este formulario) cubriendo: tildar `CHECK_CUIT` deshabilita `CHECK_PROVEEDOR`/`PROVEEDOR` y
  viceversa; buscar por un CUIT existente con una sola coincidencia autocompleta `PROVEEDOR` sin
  abrir modal; buscar por un CUIT inexistente muestra la alerta; buscar por un CUIT con múltiples
  coincidencias abre el browser `getProveedoresXCuit`; y que filtrar comprobantes tras resolver el
  proveedor por CUIT devuelve los mismos resultados que resolverlo por razón social. Verificar que
  la spec corre en verde contra la instancia local.
- [x] 6.2 (No prevista originalmente) Agregar a la spec un caso que cubra `CUIT_CLICKLIMPIAR`:
  tras resolver un proveedor por CUIT, click en el botón de limpiar deja `CUIT` y `PROVEEDOR`
  vacíos. Verificar que la spec sigue corriendo en verde.
- [x] 6.3 (No prevista originalmente) Agregar a la spec un caso que busque por el CUIT de un
  proveedor inactivo y confirme que se resuelve igual que uno activo (autocompleta `PROVEEDOR`,
  no queda excluido por su estado). Verificar que la spec sigue corriendo en verde. Los 7 tests de
  `playwright/specs/ver_comprobantes_proveedores.spec.js` corren en verde contra la instancia
  DESARROLLO.

## 7. Verificación manual

- [x] 7.1 Verificación manual (con captura o descripción explícita del desarrollador) del layout
  de la fila nueva `CHECK_CUIT`/`CUIT` en el tab Comprobante — alineación y ancho vía la propiedad
  `RESPONSIVE` (Bootstrap), sin estilos en línea ni anchos fijos — ya que la apariencia visual no
  la cubre Playwright. Confirmado por el desarrollador con captura: "Identificación"/"Buscar por
  identificación" queda en fila propia debajo de "Proveedor", y la búsqueda por CUIT de un
  proveedor inactivo (`39741255867`, JUAN CARLOS ROIKO SOLIS) resuelve y filtra los comprobantes
  correctamente.
