## 1. Base de datos (scripts en `db-scripts/consulta_saldos_pasivos/pendientes/`)

- [x] 1.1 Crear `PRV_GET_SALDOS_PASIVOS_CORTE` según `01-prv-get-saldos-pasivos-corte.sql`. Verificar con
  `extract_ddl` (procedure `PRV_GET_SALDOS_PASIVOS_CORTE`) que la firma tiene los cinco parámetros `P_*` y las
  catorce columnas de salida, y con `query_database` que
  `SELECT * FROM PRV_GET_SALDOS_PASIVOS_CORTE(NULL, NULL, CURRENT_DATE, NULL, NULL)` corre sin error y no
  devuelve filas con `SALDO_CORTE <= 0`.
- [x] 1.2 Crear `PROC_LIST_SALDOS_PASIVOS_CORTE` según `02-proc-list-saldos-pasivos-corte.sql` (después de
  1.1). Verificar con `query_database`:
  - `(NULL, NULL, NULL, NULL, NULL)` → una fila, `RESULTADO = 0`, mensaje de fecha de corte;
  - `(NULL, NULL, CURRENT_DATE, '  ', NULL)` → una fila, `RESULTADO = 0`, mensaje de criterio;
  - `(DATE '2026-02-01', DATE '2026-01-01', CURRENT_DATE, NULL, NULL)` → una fila, `RESULTADO = 0`, mensaje de
    rango;
  - `(DATE '1900-01-01', NULL, CURRENT_DATE, NULL, NULL)` → todas las filas con `RESULTADO = 1` y los mismos
    `TOTAL_*` en todas.

## 2. Formulario nuevo `abm/consulta_saldos_pasivos`

- [x] 2.1 Formulario en blanco, creado por el desarrollador desde el IDE JK3 (`crear_formulario` falló):
  proceso `abm/consulta_saldos_pasivos`, nombre "Saldos de pasivos financieros a fecha de corte", categoría
  421 "Consultas", plantilla 1, módulo `FONDOS`, tomado en esta instancia. **Queda: 111741710** (el IDE creó
  también 111741711 y 111741712 con el mismo proceso). La estructura se armó primero en 111741712 y, a
  pedido del desarrollador, se reconstruyó igual en 111741710 (controles 1117412423–1117412436, grilla
  1117412425); 111741711 y 111741712 se borraron el 2026-10-20 con
  `aplicados/20261020-03-del-formularios-duplicados.sql` (manual; sin respaldo en `rollback/`, a pedido del
  desarrollador). Verificar que aparece
  `JK3-ADA/Forms/<codProceso>-consulta_saldos_pasivos/` y leer su `AGENTS.md` (skills, esquema de eventos,
  variables globales) antes de seguir.
- [x] 2.2 `crear_webservice_desde_procedure` (`PROC_LIST_SALDOS_PASIVOS_CORTE`, linkeado al formulario).
  Verificar con `consultar_parametros_webservice` los nombres registrados (`P_FECHA_DESDE`, `P_FECHA_HASTA`,
  `P_FECHA_CORTE`, `P_NRO_DOCUMENTO`, `P_COD_CUENTA`) y sus tipos (`Date`, `VarChar`, `Integer`), y en
  `dependencias/dependencias.json` que figura el webservice.
- [x] 2.3 Filtros y botones con `crear_control` (tipos según `listar_tipos_control`, anchos solo por
  `RESPONSIVE`): `FECHA_DESDE`, `FECHA_HASTA`, `FECHA_CORTE` (FECHA, 27; título "Saldo al", `REQUERIDO` 1),
  `COD_CUENTA` (SELECT AJAX, 17, `DATASET` `SELECT * FROM PROC_GET_CUENTAS_FONDOS_PASIVOS`, clave
  `COD_CUENTA`, descripción `DESCRIPCION`), `NRO_DOCUMENTO_IN` (INPUT TEXT, 1), `BTN_BUSCAR` y `BTN_EXPORTAR`
  (25). Layout del mockup de la tarea: fila 1 con las tres fechas, fila 2 con Cuenta, Nro. documento y
  botones. Revisar `ORDEN` después de crear (la tool no lo asigna en secuencia).
- [x] 2.4 Grilla y totales: `GRILLA_SALDOS` (SELGRID, 20, sin multiselección ni edición) con
  `agregar_columna_grilla` para `FECHA` (Fecha), `CUENTA_FONDO` (Cuenta fondo), `TERCERO` (Tercero),
  `NRO_DOCUMENTO` (Nro. documento), `NRO_COMPROBANTE` (Comprobante), `LEYENDA` (Leyenda), `CONCEPTO`
  (Concepto), `EMPRESA` (Empresa), `MONTO_ORIGINAL` (Monto original), `PAGADO_CORTE` (Pagado al corte) y
  `SALDO_CORTE` (Saldo al corte), en ese orden. Las tres de importes llevan `CLASE` `jk_Numero` (GRID-02).
  Debajo, `LBL_TOTAL_ORIGINAL`, `LBL_TOTAL_PAGADO` y `LBL_TOTAL_SALDO` (STATIC, 6) con `CLASE` `jk_Moneda`
  (CTRL-02).
- [x] 2.5 `crear_evento_formulario` `SCRIPTS` con `let ultimoResultado = [];` y las funciones:
  `limpiarResultado` (vacía `GRILLA_SALDOS` con `FuncionesGrillas.llenarGrilla(id, [])`, porque `limpiarGrilla` no figura en `skills/api/api-grillas.md`, totales en 0,
  `ultimoResultado = []`); `buscarSaldos` (llama a `limpiarResultado`, junta los filtros omitiendo los vacíos,
  `WebserviceJKMT.Ejecutar('PROC_LIST_SALDOS_PASIVOS_CORTE', ...)`; si `res[0].RESULTADO == 0`, `BSAlert` con
  `MENSAJE_ERROR`; si viene vacío, `BSAlert` de que no hay pasivos; si no, `FuncionesGrillas.llenarGrilla`,
  guarda `ultimoResultado` y llama a `mostrarTotales`); `mostrarTotales` (escribe los `TOTAL_*` de `res[0]`
  sin formatear, EVT-01); `exportarExcel` (sin filas, `BSAlert`; si no, arma objetos con los once títulos de
  columna en orden y escribe `Saldos pasivos al <FECHA_CORTE>.xlsx` con `XLSX.utils.json_to_sheet` +
  `XLSX.writeFile`). Sin `fetch`/`alert`/`document.getElementById`. Releer en frío el `.js` generado en
  `eventos/`.
- [x] 2.6 `crear_evento_formulario` `onLoad`: `FECHA_CORTE` con la fecha del día. `crear_evento_control`
  `click` de `BTN_BUSCAR` (llama a `buscarSaldos()`) y de `BTN_EXPORTAR` (llama a `exportarExcel()`), después de
  confirmar el tipo de evento en `relaciones_controles` de `skills/esquema-eventos.json`.
- [x] 2.7 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío `form.json`/`form.html`
  buscando cada ID de 2.3 y 2.4, las clases `jk_Numero`/`jk_Moneda`, el `DATASET` de `COD_CUENTA` y las
  funciones de 2.5. (Hecho 2026-10-19: el `form.html` del VFS quedó con solo el encabezado en los tres
  formularios nuevos; se verificó contra `PROCESOS_SISTEMAS.HTML`/`JAVASCRIPT` de 111741712 y, después de reconstruirlo, de 111741710, que tienen los 14 IDs,
  las clases, las funciones y los `click` enlazados.)
- [x] 2.8 (agregada 2026-10-21, design D9 revisado) Reescribir `exportarExcel` en `SCRIPTS` con
  `WebapiJKMT.exportar('PROC_LIST_SALDOS_PASIVOS_CORTE', <copia de los filtros de la última búsqueda>,
  { _nombreArchivo_: 'Saldos pasivos al <DD-MM-YYYY>' }, ok, error)`: `buscarSaldos` guarda
  `ultimosFiltros` solo si la búsqueda trajo filas; sin filas, `BSAlert` sin llamar al servidor;
  `callbackError` con `BSAlert`. Se quitan `COLUMNAS_SALDOS` y el uso de `XLSX`. Escribir el `.js` completo,
  releerlo en frío, `compilar_y_previsualizar` (`exitoso: true`) y verificar en
  `PROCESOS_SISTEMAS.JAVASCRIPT` de 111741710 que figura `WebapiJKMT.exportar` y ya no `XLSX.writeFile`.
  **Hecho 2026-10-21:** `.js` releído en frío (todas las funciones, sin `COLUMNAS_SALDOS`), compilación
  `exitoso: true`; en `JAVASCRIPT` figuran `WebapiJKMT.exportar` y `ultimosFiltros = filtros`, no figuran
  `XLSX.writeFile` ni `COLUMNAS_SALDOS`, y `BTN_EXPORTAR_CLICK` sigue llamando a `exportarExcel()`.
- [x] 2.9 (agregada 2026-10-27, a pedido del desarrollador) Spinner en `BTN_BUSCAR` y `BTN_EXPORTAR`: helper
  `botonCargando(idBoton, cargando)` en `SCRIPTS` (deshabilita el botón y antepone
  `<i class="fa fa-spin fa-spinner"></i>`; al terminar restaura el texto). `buscarSaldos` lo activa antes de
  `WebserviceJKMT.Ejecutar` y lo quita en ambos callbacks; `exportarExcel`, en ambos callbacks de
  `WebapiJKMT.exportar`, que va en `try/catch` para no dejar el botón deshabilitado si `exportar` no existe en
  el runtime. Límite conocido: si el servidor responde sin `ruta`, `exportar` no llama a ningún callback y
  Excel queda deshabilitado hasta recargar. **Hecho 2026-10-27:** `crear_evento_formulario` `SCRIPTS` (el form
  estaba sin checkout y la primera escritura por VFS se descartó; el desarrollador lo volvió a tomar),
  compilación `exitoso: true`, `JAVASCRIPT` de 111741710 con el helper, los dos usos y el `catch`. Playwright
  temporal en DESARROLLO (ya borrado): durante la búsqueda Buscar queda deshabilitado con el spinner; al
  terminar, habilitado con "Buscar" (135 filas); Excel muestra "WebapiJKMT.exportar is not a function" y
  queda habilitado.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregar `consulta_saldos_pasivos` a `playwright/formularios.json` (con
  `playwright/scripts/generar-manifiesto.js` o entrada manual) y verificar con
  `node playwright/scripts/validar-manifiesto.js` que el formulario nuevo no figura entre las inconsistencias.
- [x] 3.2 Correr el smoke genérico, sin spec puntual (el formulario no tiene pasos previos):
  `npm test -- -g "consulta_saldos_pasivos"` (toolchain externo, ver `playwright/README.md`). Exit code
  78 = entorno inalcanzable, no es falla. **Hecho 2026-10-21:** `--project=DESARROLLO`, 1 passed
  (`111741710-consulta_saldos_pasivos abre y sus controles responden`), 0 fallas reales, exit 0.

## 4. Testing con Claude in Chrome (DESARROLLO)

- [x] 4.1 Buscar con `query_database` un pasivo de DESARROLLO con al menos dos pagos en `PAGOS_PASIVOS` con
  fechas distintas. Si no hay, generarlo desde la UI: alta del pasivo en una cuenta con
  `GENERA_PAGO_PASIVO = 1` y dos pagos parciales en fechas distintas desde Pagos Pasivos Financieros. Anotar
  `COD_MOVIMIENTO_FONDO`, haber y fecha de cada pago. **Encontrado:** `COD_MOVIMIENTO_FONDO` 1075024593,
  cuenta 1073742885, alta 27/10/2021, haber 169.500; pagos 169.000 (19/05/2025) y 500 (22/05/2025), hoy
  cancelado. Con el SP (rango 27/10/2021–27/10/2021, cuenta 1073742885): corte 18/05/2025 → 169.500 / 0 /
  169.500; corte 20/05/2025 → 169.500 / 169.000 / 500; corte 22/05/2025 → no aparece (saldo 0); corte
  26/10/2021 → sin filas (alta posterior al corte).
- [x] 4.2 En `consulta_saldos_pasivos`: "Saldo al" precargado con hoy; corte entre los dos pagos (solo
  descuenta el primero); corte anterior al alta (no aparece); corte = hoy con los mismos filtros que en Pagos
  Pasivos Financieros (mismos pasivos y saldos = columna Monto); sin "Saldo al", sin criterios y con rango
  invertido (mensajes); búsqueda sin resultados (grilla vacía y totales en 0); totales = suma de las columnas;
  exportar con y sin filas. **Avance 2026-10-20 (desarrollador, en 111741710, con capturas):** rango
  27/10/2021–27/10/2021, cuenta CAJA CHICA PF, corte 20/05/2025 → 1075024593 con 169.500 / 169.000 / 500 y
  1075024639 con 55.000 / 0 / 55.000 (su pago es del 22/05); totales 224.500 / 169.000 / 55.500; Excel con
  las mismas 2 filas y 11 columnas. Segunda tanda de capturas: "Saldo al" precargado con hoy; búsqueda sin
  resultados (grilla vacía, totales $ 0); los tres mensajes de validación; Excel sin filas avisa y no descarga;
  rango 01/01/2021–31/12/2021 + CAJA CHICA PF + corte hoy → 33 pasivos, 2.435.553 / 0 / 2.435.553, igual a la
  lógica de `PROC_LLENAR_SEMI_PAGOS_PAS_JK3` replicada en un SELECT (33 filas, 2.435.553). Corte anterior al
  alta: verificado con el SP en 4.1. Nota: la SELGRID
  muestra la columna SEL aunque `MULTISELECCION` = 0 (comportamiento del control, sin propiedad documentada
  para ocultarla).
- [x] 4.3 Abrir Pagos Pasivos Financieros (111741393) y confirmar que carga y muestra los mismos montos que
  antes de 4.2 (sin cambios). **Confirmado 2026-10-20 con captura:** rango 2021 + CAJA CHICA PF → 33 entradas,
  columna Monto igual al "Saldo al corte" de la consulta nueva. Única diferencia: el orden dentro de un mismo
  día (Pagos ordena por tercero; la consulta, por movimiento).
- [x] 4.4 (agregada 2026-10-21, después de 2.8) Excel con `WebapiJKMT.exportar` en DESARROLLO: (a) rango
  27/10/2021–27/10/2021, CAJA CHICA PF, corte 20/05/2025 → baja `Saldos pasivos al 20-05-2025` con 2 filas
  (1075024593: 169.500 / 169.000 / 500; 1075024639: 55.000 / 0 / 55.000); (b) rango 01/01/2021–31/12/2021,
  CAJA CHICA PF, corte hoy → 33 filas, saldo total 2.435.553; (c) Excel sin buscar → aviso, sin descarga;
  (d) cambiar los filtros después de buscar, sin volver a buscar → el Excel sigue trayendo lo de la grilla.
  Anotar qué columnas y formato de fecha e importes trae el archivo. Si falla (`Export/GenerarExcel` no
  publicado), anotar el mensaje textual y frenar: se decide con el desarrollador. Requiere confirmación del
  desarrollador con captura o descripción. Plenitud: repetir (a) con los datos de 5.2 después del próximo pase.
  **Avance 2026-10-21 (capturas del desarrollador):** grilla OK en (a) (2 filas, 224.500 / 169.000 / 55.500),
  (b) (33 filas) y (c) (aviso sin descarga). Pero los Excel abiertos los generó el JS viejo cacheado: 11
  títulos de la grilla, hoja "Saldos pasivos", y en (d) el archivo `Saldos pasivos al 18-05-2025.xlsx`, que el
  código nuevo no puede generar. Una descarga, `Saldos pasivos al 21-10-2026 (1).xlsx`, salió bloqueada por
  Chrome como "descarga no segura" (se interpretó como el export del servidor; el diagnóstico de abajo lo
  descarta). Con el JS nuevo, en (d) el botón Excel no responde (captura del desarrollador).
  **Diagnóstico 2026-10-21 (spec Playwright temporal, ya borrado):** en el runtime de DESARROLLO
  (`telemedicina.jakemate.net:7950`) `typeof WebapiJKMT.exportar` es `undefined` y al tocar Excel salta
  `pageerror: WebapiJKMT.exportar is not a function`: no hay llamada al servidor, ni alerta, ni descarga. La
  `cWebapiJKMT.js` de `C:\Jakemate\ADA_VFS\Resources\api` es más nueva que la publicada. **Bloqueada:** se
  decide con el desarrollador.
  **Plenitud 2026-10-21 (captura del desarrollador):** el formulario ya tiene el `exportarExcel` nuevo (lo pasó
  alguien después de la 2.8). Grilla OK con 01/01–30/06/2026, PAGARÉS, corte 30/06/2026: 1 fila, 300.000.000 /
  100.000.000 / 200.000.000. En Plenitud `exportar` existe y llega al servidor, pero falla con "No se encontró
  la carpeta solicitada 'temp' en FilesConfig.FolderAttachments": falta configurar el servidor de la API de
  Plenitud, no es un error del formulario. Hoy el Excel no funciona en Plenitud ni en DESARROLLO.
  **Rechequeo 2026-10-26 (spec Playwright temporal, ya borrado):** en DESARROLLO `typeof WebapiJKMT.exportar`
  sigue `undefined` (se carga `/js/cWebapiJKMT.js?nocache=5`). En Plenitud, el Excel de
  `consulta_afectacion_cuentas` (111741714) ya exporta (confirmado por el desarrollador), así que la carpeta
  `temp` de la API estaría resuelta: falta repetir (a) en Plenitud con los datos de 5.2.
  **Plenitud 2026-10-27 (capturas del desarrollador):** 01/01–30/06/2026, PAGARES, Saldo al 30/06/2026 →
  grilla con 1 fila (17/02/2026, BANCO CAJA SOCIAL S.A., 860007335, E-1023-00001613), totales 300.000.000 /
  100.000.000 / 200.000.000; el Excel del servidor baja con esa misma fila. Trae las 18 columnas de salida del
  SP con su nombre técnico como título (`RESULTADO`, `MENSAJE_ERROR`, `COD_MOVIMIENTO_FONDO`, `ITEM`, `FECHA`,
  `CUENTA_FONDO`, `TERCERO`, `NRO_DOCUMENTO`, `NRO_COMPROBANTE`, `LEYENDA`, `CONCEPTO`, `EMPRESA`,
  `MONTO_ORIGINAL`, `PAGADO_CORTE`, `SALDO_CORTE`, `TOTAL_MONTO_ORIGINAL`, `TOTAL_PAGADO_CORTE`,
  `TOTAL_SALDO_CORTE`), con autofiltro; fecha `17/02/2026 00:00`; importes `300.000.000,00`. Es lo que
  anticipaba D9 y el desarrollador aceptó. **Cerrada con salvedad:** (a) verificada en Plenitud; (b)–(d) no se
  pueden probar con el export en DESARROLLO mientras su runtime no publique `WebapiJKMT.exportar` (no es un
  problema del formulario). (c) no depende de `exportar` (avisa antes de llamarlo) y quedó verificada el
  2026-10-21. (d) se cumple por código: `exportarExcel` envía `ultimosFiltros`, no los controles.

## 5. Verificación manual

- [x] 5.1 Abrir el Excel exportado en 4.2 y confirmar que filas, columnas y orden coinciden con
  `GRILLA_SALDOS`. Requiere confirmación del desarrollador con captura o descripción. **Confirmado
  2026-10-20 con captura:** `Saldos pasivos al 20-05-2025.xlsx`, hoja "Saldos pasivos", 2 filas y las 11
  columnas en el orden de la grilla.
- [x] 5.2 En Plenitud, después del pase: con Fecha desde 01/01/2026, Fecha hasta 30/06/2026 y Saldo al
  30/06/2026, el pagaré E-1023-00001613 muestra 300.000.000 / 100.000.000 / 200.000.000; con Saldo al
  01/09/2026, Saldo al corte 150.000.000. Antes, con `firebird-plenitud`, contar los `MOVIMIENTOS_FONDOS` con
  hora distinta de 00:00 (riesgo del design). Requiere confirmación del desarrollador con captura o
  descripción. **Avance 2026-10-20 (capturas del desarrollador en Plenitud):** prechequeo OK (16 columnas,
  solo "Reversión de fondos" empieza con "Reversi", SPs inexistentes); scripts 01 y 02 aplicados a mano;
  `PROC_LIST_SALDOS_PASIVOS_CORTE` con cuenta 13702 → 1336943 / E-1023-00001613: corte 30/06/2026 →
  300.000.000 / 100.000.000 / 200.000.000, corte 01/09/2026 → 300.000.000 / 150.000.000 / 150.000.000;
  movimientos 2026 con hora: 0 de 298.348 (riesgo cerrado). Después del pase, desde el formulario en
  Plenitud (capturas 2026-10-20): una sola fila, BANCO CAJA SOCIAL S.A. / PAGARES / E-1023-00001613
  (17/02/2026); totales 300.000.000 / 100.000.000 / 200.000.000 con corte 30/06 y 300.000.000 / 150.000.000 /
  150.000.000 con corte 01/09.

## 6. Documentación

- [ ] 6.1 Al archivar, redactar la guía de usuario del formulario para el HelpDesk (`P_AUDIENCIA` 0, con
  `importar_articulo_helpdesk` del MCP de documentación, en Borrador y con confirmación explícita antes de
  publicar; el MCP `documentacion-jakemate-mcp` hoy requiere autorización). La guía explica la limitación de
  pagos revertidos (escenario "Limitación de pagos revertidos" del spec). Verificar que el borrador la
  menciona antes de publicarlo.
  **Pendiente al archivar (2026-10-27):** el conector `documentacion-jakemate-mcp` necesita la autorización de
  un administrador de la organización; el desarrollador decidió archivar sin la guía. Se hace aparte cuando el
  conector esté disponible.
