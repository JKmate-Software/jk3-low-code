## 1. Base de datos (solo scripts; la ejecución requiere confirmación del desarrollador)

- [x] 1.1 Escribir el script en `db-scripts/cambiar_lugar_receptaculo/pendientes/prv_set_semi_lugares_cod_inhumacion.sql`
  con el `CREATE OR ALTER PROCEDURE PRV_SET_SEMI_LUGARES` que agrega `P_COD_INHUMACION INTEGER`
  al final y cuenta como libre `DISPONIBLE_INHUMAR = 1` o fila en `LUGAR_INHUMACION` para esa
  inhumación (design.md, decisión 5), con encabezado Nombre/Descripción/Última modificación/
  Precondiciones/Postcondiciones y el DDL anterior como bloque comentado de rollback. Verificar:
  el archivo existe y el SQL coincide con `extract_ddl` actual salvo el parámetro y la condición.
- [x] 1.2 Escribir el script en `db-scripts/cambiar_lugar_receptaculo/pendientes/proc_set_semi_lugares_cod_inhumacion.sql`
  con el `CREATE OR ALTER PROCEDURE PROC_SET_SEMI_LUGARES` que agrega
  `P_COD_INHUMACION INTEGER DEFAULT NULL` al final y lo pasa en las dos llamadas a
  `PRV_SET_SEMI_LUGARES`, con encabezado y rollback comentado. Verificar: firma de salida
  (`FILTRO`, `CANT_LUGARES`, `NIVEL_INICIO`, `LUGAR_INICIO`, `RESULTADO`, `MENSAJE_ERROR`) sin
  cambios. Si ambos scripts van en un solo archivo, el privado debe ir primero.

## 2. Webservice PROC_SET_SEMI_LUGARES (después de aplicados los scripts del grupo 1)

- [x] 2.1 Agregar el parámetro `P_COD_INHUMACION` (`Integer`) con `agregar_parametro_webservice` y
  agregar `@P_COD_INHUMACION` al final del SSQL con `modificar_webservice`. Verificar con
  `consultar_parametros_webservice` y `consultar_webservice_por_nombre`.

## 3. Estructura del formulario (tools MCP)

- [x] 3.1 Crear el control `selInhumacion` (TITULO "Inhumado", `RESPONSIVE` `col-md-12`) con
  `crear_control` dentro de `CONTROL_FORM_1117411646`, antes de `nroInhumacion` (`mover_control`).
  Hecho: control 1117412293.
- [x] 3.2 **Manual (desarrollador)**: cambiar `selInhumacion` a tipo SELECT AJAX con DATASET
  `SELECT COD_INHUMACION, NOMBRE_INHUMADO FROM PROC_GET_INHUMACIONES_X_PARCELA(@COD_PARCELA_ENTRADA, NULL)`, `CAMPO_CLAVE_DATASET`
  `COD_INHUMACION`, `CAMPO_DESC_DATASET` `NOMBRE_INHUMADO`. Verificar en `form.json` (tras 3.4)
  `COD_TIPO_CONTROL` 17 y esas propiedades.
- [x] 3.3 Crear el evento `ONSELECTITEM` de `selInhumacion` con `crear_evento_control`, cuyo cuerpo
  solo llama `cargarInhumacion(value)`; comentar el cuerpo de
  `eventos/111741458-1117412293-selInhumacion_CHANGE.js` con fecha y motivo. Verificar ambos en
  `eventos/` y `eventos.json`.
- [x] 3.4 `compilar_y_previsualizar`, esperar `exitoso: true` y releer en fresco `form.json` /
  `form.html` buscando `selInhumacion` (debe figurar como `SELECT AJAX - #selInhumacion` antes de
  `nroInhumacion`).

## 4. JS de eventos

- [x] 4.1 En `eventos/111741458-FORM_SCRIPTS.js`: variable `inhumacionesParcela` (cache de
  `getInhumacionesXParcela`); `BuscadorPropuestas_Callback` limpia `selInhumacion` (`clean()`),
  fija `JKSelectInstances["selInhumacion"].filtros = {COD_PARCELA_ENTRADA: ...}` y preselecciona con
  `selectItem(COD_INHUMACION, NOMBRE_INHUMADO)` `resultados.COD_INHUMACION` o la única fila, sin
  usar más `resultados[0]` (depende de 3.2). Verificar el
  escenario "Búsqueda por Propuesta con varios inhumados" y "Búsqueda por Nombre Inhumado".
- [x] 4.2 Agregar `cargarInhumacion(codInhumacion)` (design.md, decisión 3; invocada solo desde `ONSELECTITEM`): setea
  `COD_INHUMACION_HIDDEN`, limpia `FILTRO_HIDDEN`, carga `nroInhumacion`/`nomInhumado`/
  `selReceptaculo` desde la fila cacheada y el mapa; sin valor limpia esos campos. Verificar
  escenario "Cabecera y receptáculo de Penisi" y "Cambio de inhumado seleccionado".
- [x] 4.3 `crearLugarParcela(codParcela, alTerminar)`: `.empty()` de `selNivel`/`selPos` antes de
  cargar y llamada a `PROC_GET_LUGAR_INHUMACION_X_INH` dentro de `alTerminar`; reemplazar
  `alert(error)` por `BSAlert`. Verificar escenario "Búsquedas repetidas".
- [x] 4.4 `LimpiarDatos_Callback`: `filtros = {}` + `clean()` de `selInhumacion`, vaciar `COD_INHUMACION_HIDDEN`,
  `FILTRO_HIDDEN` e `inhumacionesParcela`. Verificar escenario "Limpiar tras una búsqueda".
- [x] 4.5 En `eventos/111741458-111747517-BTNFIJAR_CLICK.js` enviar `P_COD_INHUMACION`
  (`COD_INHUMACION_HIDDEN` o `undefined`) y reemplazar `alert` por `BSAlert`. Verificar escenarios
  "Mismo lugar, receptáculo más chico" y "Lugar ocupado por otra inhumación".
- [x] 4.6 En `eventos/111741458-111747527-BTNSEL_CLICK.js` comentar el cuerpo con fecha y motivo
  (control 111747527 inexistente). Verificar que el archivo quede sin código ejecutable.
- [x] 4.7 `compilar_y_previsualizar` final, esperar `exitoso: true` y releer en fresco
  `form.html` buscando `cargarInhumacion` y `P_COD_INHUMACION`.
- [x] 4.8 (Surgida en la prueba E2E) En `eventos/111741458-111747518-BTNACTUALIZAR_CLICK.js`: tras
  Actualizar, recargar nivel/posición de la inhumación vía el callback de `crearLugarParcela` (antes
  quedaban en 1/1 porque ahora las opciones se vacían), refrescar receptáculo en
  `inhumacionesParcela` y `alert` → `BSAlert`. Verificado: tras Actualizar muestra 3/1.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Crear `playwright/specs/cambiar_lugar_receptaculo.spec.js` con datos reales de
  DESARROLLO (la parcela 80871 del ticket no existe ahí; equivalentes: parcela 94378049 con 3
  inhumados en niveles 1/2/3 x 6 lugares, y parcela 94413561 con uno solo), cubriendo: selector
  sin selección filtrado por `COD_PARCELA_ENTRADA` con los 3 inhumados; preselección por
  `COD_INHUMACION` 1815 con cabecera 1795 / BAEZ DE NOBILE, receptáculo, nivel/pos y mapa propios;
  autoselección con una sola inhumación; cambio de inhumado; Nivel/Pos sin duplicados tras 3
  búsquedas; Fijar URNA X 1 L en 3/1 con 1811 sin error; Fijar en 2/1 con 1811 rechazado; Limpiar.
  El frame se simula llamando `BuscadorPropuestas_Callback`. Resultado: 8/8 en verde.

## 6. Testing con Claude in Chrome

- [x] 6.1 Reproducir el caso del ticket (parcela 80871) antes de fijar el spec de Playwright:
  elegir Penisi, Fijar CENIZAS en 3/5 y Actualizar; registrar lo observado en el mapa.
  A pedido del desarrollador se hizo sin Claude in Chrome, con un script Playwright contra
  DESARROLLO y datos equivalentes (parcela 94378049, inhumación 1811 BOGADO): selector por parcela
  con 3 inhumados, cambio de inhumado, Limpiar, búsqueda repetida sin duplicados, Fijar en 2/1
  rechazado y Fijar/Actualizar en el mismo lugar (mapa con "Esta Inhumacion" solo en los lugares
  nuevos y el resto "Disponible").

## 7. Verificación manual

- [x] 7.1 Tras Actualizar Penisi a CENIZAS en 3/5 (en una base de prueba), confirmar por consulta
  que `INHUMACION.COD_RECEPTACULO` es CENIZAS y `LUGAR_INHUMACION` tiene una sola fila 3/5, y que
  en el caso "2 lugares a 1" el lugar sobrante quedó con el estado de `selEstadoDisp` sin fila en
  `LUGAR_INHUMACION`. Requiere confirmación del desarrollador (captura o descripción de lo visto),
  ya que modifica datos reales.
  Ejecutado por el agente a pedido explícito del desarrollador (2026-09-24), en DESARROLLO sobre
  1811, con estados VENDIDA (2) / OCUPADA (3), verificado por consulta en cada paso:
  FERETRO 3/1-6 → URNA REDUCCION: `COD_RECEPTACULO` 25, filas solo 3/1-2, 3/3-6 en estado 2 sin
  fila; → URNA X 1 L: `COD_RECEPTACULO` 5, fila solo 3/1, 3/2 en estado 2 sin fila (2 lugares a 1).
  Revertido a FERETRO 3/1-6 en estado 3 (única diferencia con el original: `INHUMACION.NIVEL` pasó
  de NULL a 3, lo que graba `PROC_UPD_LUGAR_INHUMACION`).
