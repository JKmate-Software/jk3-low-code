## 1. Base de datos (scripts en `db-scripts/consulta_reasignaciones_saldos/pendientes/`)

- [x] 1.1 Crear tabla `HIST_REASIG_SALDOS_A_FAVOR`, generador `GEN_HIST_REASIG_SALDOS_A_FAVOR`, PK e índices
  según `01-tabla-hist-reasig-saldos-a-favor.sql`. Verificar con `extract_ddl` (table
  `HIST_REASIG_SALDOS_A_FAVOR`) que existen columnas, PK y los tres índices.
- [x] 1.2 Modificar `JKMT_CAMBIO_CLIENTES_PAGO` (parámetro `COD_USUARIO` + insert de historial) según
  `02-jkmt-cambio-clientes-pago.sql`. Antes de aplicar, re-correr `JKMT_DONDE_SE_USA('JKMT_CAMBIO_CLIENTES_PAGO',
  NULL, NULL, NULL)` y confirmar que el único consumidor sigue siendo `anularCambioClientes`. Verificar con
  `extract_ddl` que la firma tiene tres parámetros.
- [x] 1.3 Crear `PROC_LIST_HIST_REASIG_SALDOS` según `03-proc-list-hist-reasig-saldos.sql`. Verificar con
  `query_database`: `SELECT * FROM PROC_LIST_HIST_REASIG_SALDOS(CURRENT_DATE - 30, CURRENT_DATE, NULL, NULL)`
  corre sin error, y con `FECHA_DESDE` nula no devuelve filas.

## 2. Formulario `abm/cambioClientesCobroNoImputado` (1118515005)

- [x] 2.1 Hacer checkout del formulario en esta instancia (no `tomar_formulario_inspeccion`: es solo lectura
  y bloquea la edición). Al 2026-10-14 lo tiene tomado APELAEZ-FUTURONUEVO-OFICJK (111746): pedirle que lo
  libere antes. Leer su
  `AGENTS.md`; confirmar el nombre de la variable global del usuario logueado (`_cod_usuario`) en sus skills.
  Verificar que existe `JK3-ADA/Forms/1118515005-cambioClientesCobroNoImputado/`.
- [x] 2.2 Webservice `anularCambioClientes`: `agregar_parametro_webservice` (`COD_USUARIO`, tipo `Integer`) y
  `modificar_webservice` con SSQL
  `EXECUTE PROCEDURE JKMT_CAMBIO_CLIENTES_PAGO(@COD_MOVIMIENTO, @COD_CLIENTE_REC, @COD_USUARIO);`. Verificar
  con `consultar_webservice_por_nombre` y `consultar_parametros_webservice`.
- [x] 2.3 Evento `CONTROL_FORM_11185232_CLICK`: reescribir el código completo agregando
  `COD_USUARIO: _cod_usuario` a la llamada de `anularCambioClientes` (edición del `.js` en `eventos/` o
  `crear_evento_control` con el código entero). Releer en frío contra el original (validaciones de emisor y
  receptor, `BSAlert` de éxito y error intactos).
- [x] 2.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en `form.html` (búsqueda puntual de
  `CONTROL_FORM_11185232_CLICK`) que la llamada incluye `COD_USUARIO`.

## 3. Formulario nuevo `abm/consulta_reasignaciones_saldos`

- [x] 3.1 `crear_formulario` con proceso `abm/consulta_reasignaciones_saldos`, nombre "Consulta de
  reasignaciones de saldos a favor", módulo `FONDOS`. Verificar que aparece la carpeta
  `JK3-ADA/Forms/<codProceso>-consulta_reasignaciones_saldos/` y leer su `AGENTS.md`.
- [x] 3.2 `crear_webservice_desde_procedure` (`PROC_LIST_HIST_REASIG_SALDOS`, linkeado al formulario) y
  verificar con `consultar_parametros_webservice` que `FECHA_DESDE`/`FECHA_HASTA` quedaron `Date` y
  `COD_USUARIO`/`COD_CLIENTE` `Integer`.
- [x] 3.3 `linkear_webservice_formulario` para `Get_Usuarios` y `PROC_GET_FORMATO_COMPROBANTE`, y
  `linkear_browser_formulario` para `BrowserGetClientesXParam`. Verificar en `dependencias/dependencias.json`
  que figuran los cuatro objetos.
- [x] 3.4 Controles con `crear_control` (tipos según `listar_tipos_control`, anchos solo por `RESPONSIVE`):
  `FECHA_DESDE`, `FECHA_HASTA`, `COD_USUARIO_FILTRO` (SELECT 2, `COD_TIPO_CONTROL` 16, con
  `DATASET` sobre `PROC_GET_USUARIOS`, `CODIGO`/`DESCRIPCION`; el 17 es SELECT AJAX, no aplicaba), `CODIGO_CLIENTE`, `NOMBRE_CLIENTE` (solo lectura), `COD_CLIENTE`
  (oculto), `BTN_BUSCAR_CLIENTE`, `BTN_LIMPIAR_CLIENTE`, `BTN_CONSULTAR`, `BTN_EXPORTAR_EXCEL`,
  `BTN_IMPRIMIR_MOVIMIENTO`, `GRILLA_HISTORIAL` (SELGRID, tipo 20: el DATAGRID 19 es editable y agrega la
  barra Agregar/Editar/Borrar). Layout según el mockup de la tarea #6333; `ORDEN` revisado tras crear (la
  tool no lo asigna en secuencia).
- [x] 3.5 Columnas de `GRILLA_HISTORIAL` con `agregar_columna_grilla`: `FECHA_HORA`, `USUARIO`,
  `COD_MOVIMIENTO_FONDO`, `COD_TALONARIO`, `NRO_COMPROBANTE`, `CODIGO_CLIENTE_ORIGEN`,
  `NOMBRE_CLIENTE_ORIGEN`, `CODIGO_CLIENTE_DESTINO`, `NOMBRE_CLIENTE_DESTINO`, `MONTO`, `SALDO` (selección de
  fila simple).
- [x] 3.6 `crear_evento_formulario` `SCRIPT` con `obtenerFiltros`, `validarFiltros` (fechas obligatorias y
  desde ≤ hasta, `BSAlert`), `cargarGrilla` (`WebserviceJKMT.Ejecutar('PROC_LIST_HIST_REASIG_SALDOS', ...)` +
  `FuncionesGrillas.llenarGrilla`, aviso si viene vacío), `exportarExcel`
  (`PROC_LIST_HIST_REASIG_SALDOS` con los filtros → `XLSX.utils.json_to_sheet` + `XLSX.writeFile`; el
  `WebapiJKMT.exportar` previsto no existe en el runtime), `cargarUsuarios` (combo desde `Get_Usuarios` +
  `select2()`), `buscarCliente` (`BrowsersJKMT.Iniciar('BrowserGetClientesXParam', ...)`)
  y `imprimirMovimiento` (fila seleccionada → `PROC_GET_FORMATO_COMPROBANTE` con `COD_MOVIMIENTO_FONDO` →
  `ReporteJKMT.stimulsoft(REPORTE_JK3, JSON.parse(JSON_PARAMETROS), '', false)`; sin fila o `RESULTADO = 0`
  → `BSAlert`). Parámetros nulos se omiten (no `null`). Verificar la grafía `ReporteJKMT.stimulsoft` contra
  `btnVerMovimientoOriginal_CLICK`.
- [x] 3.7 `crear_evento_formulario` `onLoad`: `FECHA_DESDE`/`FECHA_HASTA` por defecto en el día actual.
  `crear_evento_control` `click` para `BTN_BUSCAR_CLIENTE`, `BTN_LIMPIAR_CLIENTE`, `BTN_CONSULTAR`,
  `BTN_EXPORTAR_EXCEL` y `BTN_IMPRIMIR_MOVIMIENTO`, cada uno llamando solo a su función del `SCRIPT`
  (confirmar el tipo de evento en `relaciones_controles` de `skills/esquema-eventos.json`).
- [x] 3.8 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío `form.json`/`form.html`
  buscando cada ID de 3.4 y las funciones de 3.6.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Agregar `consulta_reasignaciones_saldos` a `playwright/formularios.json` (regenerando con
  `playwright/scripts/generar-manifiesto.js` o entrada manual) y verificar con
  `node playwright/scripts/validar-manifiesto.js`. (Entrada manual 111741709, en orden. El validador da
  exit 1 por 14 inconsistencias previas de specs puntuales no declarados, ninguna de este formulario.)
- [ ] 4.2 Correr el smoke genérico de ambos formularios (ya cubiertos por el manifiesto, sin spec puntual):
  `npm test -- -g "cambioClientesCobroNoImputado"` y `npm test -- -g "consulta_reasignaciones_saldos"`
  (toolchain externo, ver `playwright/README.md`). Exit code 78 = entorno inalcanzable, no falla.
  **PENDIENTE (no corrido):** sin `node_modules` en `playwright/` al 2026-10-14; el desarrollador decidió
  archivar sin correrlo. Lo que cubre el smoke (abre y responde) se verificó a mano en los grupos 5 y 6.

## 5. Testing con Claude in Chrome

- [x] 5.1 En DESARROLLO, reasignar un cobro no imputado de prueba en `cambioClientesCobroNoImputado` y
  confirmar con `query_database` que hay una fila nueva en `HIST_REASIG_SALDOS_A_FAVOR` con cliente origen,
  destino, `COD_USUARIO` del usuario logueado y montos (incluir un movimiento con varias filas en
  `SALDOS_A_FAVOR`, p. ej. `COD_MOVIMIENTO_FONDO` 1074170754).
- [x] 5.2 En `consulta_reasignaciones_saldos`: consultar sin fechas (aviso), con rango que incluya la prueba
  (aparece la fila), filtrar por usuario y por cliente origen y destino; exportar a Excel; imprimir con y
  sin fila seleccionada.

## 6. Verificación manual

- [x] 6.1 Abrir el Excel exportado y confirmar que columnas y filas coinciden con la grilla (el contenido del
  archivo no lo cubre Playwright). Requiere confirmación del desarrollador con captura o descripción.
- [x] 6.2 Confirmar visualmente el reporte de impresión del movimiento de fondos (formato correcto según el
  talonario). Requiere confirmación del desarrollador con captura o descripción.
