# Tasks

## 1. Base de datos

- [x] 1.1 Extraer el estado actual de `PROC_DATOS_ARTICULOS` con `extract_ddl` (`jk3-TEPIC`) a
  `db-scripts/catalogos_articulos/rollback/PROC_DATOS_ARTICULOS-rollback.sql` (con `SET TERM`), y del webservice
  111741267 su SSQL actual (`SELECT * FROM PROC_DATOS_ARTICULOS`, sin parámetros) en el encabezado. Verificar
  que el archivo existe y contiene el `CREATE OR ALTER` sin parámetros de entrada.
- [x] 1.2 Crear `PRV_GET_TIPOS_IMP_ARTICULO` con `db-scripts/catalogos_articulos/pendientes/01-prv-get-tipos-imp-articulo.sql`.
  Verificar con `EXECUTE PROCEDURE PRV_GET_TIPOS_IMP_ARTICULO('5006')` (o `SELECT` sobre `RDB$PROCEDURES`) que
  existe y devuelve `IVA  16%: IVA 16%`.
- [x] 1.3 Modificar `PROC_DATOS_ARTICULOS` con `db-scripts/catalogos_articulos/pendientes/02-proc-datos-articulos.sql`.
  Verificar: `SELECT COUNT(*) FROM PROC_DATOS_ARTICULOS(NULL, NULL, NULL)` igual al conteo previo sin
  parámetros (anotarlo antes de aplicar); `(<agrupación>, NULL, NULL)` solo trae esa `AGRUPACION`;
  `(<agrupación>, <subgrupo>, NULL)` solo ese subgrupo; `(NULL, NULL, 1)` sin ningún `COD_ARTICULO` presente en
  `PARCELA`; `COD_CUENTA_VENTA_1` = `JERARQUIA_DESCRIPCION`; `CONDICION_IMPUESTO_VENTA` sin espacios finales;
  medir el tiempo sin filtros.
  - Resultado (2026-11-19, DESARROLLO): previo 38.653 = nuevo `(NULL, NULL, NULL)` 38.653. `(8019, NULL, NULL)`:
    3.103 filas, solo `ACTIVO FIJO`. `(8019, 10181, NULL)`: 1.886 filas, todas `COD_SUBGRUPO` 10181.
    `(NULL, NULL, 1)`: 8.839 filas, ninguna en `PARCELA` (= artículos sin parcela del total). 33.488 filas con
    cuenta de venta: 0 diferencias contra `JERARQUIA_DESCRIPCION`; 0 `CONDICION_IMPUESTO_VENTA` con espacios;
    3.662 con `TIPOS_IMPUESTO`. Tiempo: la tool no lo informa; el `COUNT` completo respondió sin demora notable.
    Respaldo renombrado a `rollback/20261119-02-proc-datos-articulos-rollback.sql`.

- [x] 1.4 Revisión 2026-11-19 (D3): `IMPUESTOS` con solo la alícuota. Respaldos ya extraídos con `extract_ddl` en
  `db-scripts/catalogos_articulos/rollback/03-prv-get-tipos-imp-articulo-rollback.sql` y
  `rollback/04-proc-datos-articulos-rollback.sql`. Aplicar `pendientes/03-prv-get-tipos-imp-articulo.sql` y después
  `pendientes/04-proc-datos-articulos-impuestos.sql`. Verificar: `EXECUTE PROCEDURE PRV_GET_TIPOS_IMP_ARTICULO('5006')`
  devuelve `IVA 16%`; `SELECT FIRST 5 IMPUESTOS FROM PROC_DATOS_ARTICULOS(NULL, NULL, NULL) WHERE IMPUESTOS IS NOT NULL`
  sin `: `; el conteo sin filtros sigue en 38.653.
  - Resultado (2026-11-19, DESARROLLO, `firebird-desarrollo`): 03 y 04 aplicados (1/1 sentencia cada uno), en
    `aplicados/20261119-03-...` y `aplicados/20261119-04-...`, con los respaldos renombrados `rollback/20261119-0{3,4}-...`.
    Artículo 5006 → `IVA 16%` (verificado con `SELECT` sobre `PROC_DATOS_ARTICULOS`: el `EXECUTE PROCEDURE` falla por
    un error de la tool, no del SQL). Sin filtros: 38.653 filas; 8.216 con `IMPUESTOS`, que son exactamente las filas
    con tipos en `ARTICULOS_TIPOS_ALICUOTAS` (el 3.662 de la 1.3 no coincide; la regla de nulos no cambió), y 0 con `: `.
    Valores: `IVA 16%` (8.212), `IVA  16%` (3, tipos sin alícuota de venta: cae al nombre del tipo), `IVA RET HONORARIOS 10.67%` (1).

- [x] 1.5 Segunda revisión 2026-11-19 (D3): alícuota de compra y renombres. Respaldos en
  `db-scripts/catalogos_articulos/rollback/05-prv-get-tipos-imp-articulo-compra-venta-rollback.sql` y
  `rollback/06-proc-datos-articulos-compra-venta-rollback.sql` (estado vigente = `aplicados/20261119-03-...` y
  `aplicados/20261119-04-...`, aplicados en esta sesión). Aplicar seguidos `pendientes/05-prv-get-tipos-imp-articulo-compra-venta.sql`
  y `pendientes/06-proc-datos-articulos-compra-venta.sql`. Verificar: 38.653 filas sin filtros; artículo 5006 con
  `IMPUESTOS_COMPRAS` e `IMPUESTOS_VENTAS` = `IVA 16%`; filas con alguna de las dos no nula = filas con tipos en
  `ARTICULOS_TIPOS_ALICUOTAS`; columnas `CONDICION_IMPUESTO`, `IMPUESTOS_COMPRAS`, `IMPUESTOS_VENTAS` en `RDB$PROCEDURE_PARAMETERS`.
  - Resultado (2026-11-19, DESARROLLO, `firebird-desarrollo`): 05 y 06 aplicados seguidos (1/1 sentencia cada uno), en
    `aplicados/20261119-05-...` y `aplicados/20261119-06-...`, con los respaldos `rollback/20261119-0{5,6}-...`.
    `RDB$PROCEDURE_PARAMETERS`: `PROC_DATOS_ARTICULOS` termina en `CONDICION_IMPUESTO`, `IMPUESTOS_COMPRAS` e `IMPUESTOS_VENTAS`
    (20-22) y el privado tiene esas dos salidas. 5006: Gravado / `IVA 16%` / `IVA 16%`. Sin filtros: 38.654 filas, igual
    a la suma de `SERVICIOS`+`BIENES_CAMBIO`+`BIENES_USO`+`INSUMOS` (hubo un cambio de datos en DESARROLLO desde la 1.4:
    eran 38.653). 8.215 filas con impuestos = filas con tipos en `ARTICULOS_TIPOS_ALICUOTAS`. 5 con compra distinta de
    venta (p. ej. EDIF-1058: compra `IVA 16%`, venta `IVA RET HONORARIOS 10.67%`; el resto por un tipo sin alícuota,
    que muestra el nombre del tipo `IVA  16%`).

## 2. Webservice y consumidores

- [x] 2.1 `modificar_webservice` sobre `PROC_DATOS_ARTICULOS` (111741267): SSQL
  `SELECT * FROM PROC_DATOS_ARTICULOS(@P_COD_AGRUPACION, @P_COD_SUBGRUPO, @P_OMITIR_PARCELAS)`;
  `agregar_parametro_webservice` `P_COD_AGRUPACION`, `P_COD_SUBGRUPO` (`Integer`) y `P_OMITIR_PARCELAS`
  (`Smallint`). Verificar con `consultar_parametros_webservice` que los
  nombres registrados son exactamente esos.
- [x] 2.2 Verificar `abm/ordenescompra` (`CONTROL_FORM_111748358_CLICKBUSCAR`): confirmar si llama al webservice
  `PROC_DATOS_ARTICULOS` o solo a `PROC_DATOS_ARTICULOS_RET`. Si lo llama, comprobar que sin informar los
  parámetros (el backend completa con null) sigue devolviendo datos. Dejar el resultado anotado en esta task.
  - Resultado (2026-11-19): falso positivo. La última versión de `CONTROL_FORM_111748358_CLICKBUSCAR`
    (`PROCESOS_SIS_CONTROL_EVENTOS`, control 111748358, evento 3000, mod. 1) solo nombra
    `PROC_DATOS_ARTICULOS_RET`; sin esa cadena no queda ninguna mención a `PROC_DATOS_ARTICULOS`. El único
    evento que usa el webservice es `BTNEXPORTAREXCEL_CLICK` (111748988) de este formulario.
- [x] 2.3 Declarar en `dependencias/dependencias.json` el webservice `PROC_DATOS_ARTICULOS`
  (`linkear_webservice_formulario`), mostrando antes la tabla de dependencias y pidiendo ok.

## 3. Formulario

- [x] 3.1 Confirmar en `skills/esquema-eventos.json` (`relaciones_controles`) qué eventos admite el tipo 17 y que
  `PROC_GET_AGRUPACIONES` / `PROC_GET_SUBGRUPO_X_AGRUPACION` sirven como `DATASET` de SELECT AJAX (formato del
  `DATASET` según `skills/add_control.md`).
  - Resultado: el tipo 17 admite 2, 3, 12-16, 24 (`onSelectItem`) y 25 (`onSearch`); la cascada se engancha con
    `crear_evento_control` `onSelectItem`. `DATASET` es SQL (en `form.json` sale en base64), con parámetros `@X`
    que se completan desde `SelectJKMT().filtros` (ej. `movimientosfondos`: `... = @COD_TIPO_COMPROBANTE`).
    `selAgrupacion`: `SELECT * FROM PROC_GET_AGRUPACIONES`, clave `COD_AGRUPACION`, descripción `DESCRIPCION`.
    `selSubgrupo`: `SELECT * FROM PROC_GET_SUBGRUPO_X_AGRUPACION(@COD_AGRUPACION_ENTRA)`, clave `COD_AGRUPACION`
    (es el código del subgrupo), descripción `DESCRIPCION`.
- [x] 3.2 `crear_control` `selAgrupacion` (tipo 17, título "Agrupación", `RESPONSIVE` `col-md-4`, `DATASET`
  `PROC_GET_AGRUPACIONES`) y `selSubgrupo` (tipo 17, título "Subgrupo", `RESPONSIVE` `col-md-4`, `DATASET`
  `PROC_GET_SUBGRUPO_X_AGRUPACION`) y `chkOmitirParcelas` (INPUT CHECK, tipo 2, título "Omitir parcelas",
  `RESPONSIVE` `col-md-4`, desmarcado); `mover_control` para que queden antes de `btnExportarExcel`.
- [x] 3.3 En `eventos/111741531-FORM_SCRIPTS.js` (código completo, releído en frío contra el original): agregar
  `inicializarFiltros()`/handler de cascada (D7) y `exportarCatalogo()` (D8, con `P_OMITIR_PARCELAS` según D9); comentar `generateAsExcel` con
  fecha. Enganchar la cascada con `crear_evento_control` `onSelectItem` en `selAgrupacion` si 3.1 lo admite; si
  no, desde un evento de carga del formulario creado con `crear_evento_formulario`.
- [x] 3.4 Reescribir `eventos/111741531-111748988-BTNEXPORTAREXCEL_CLICK.js` para que solo llame
  `exportarCatalogo()`; releer en frío.
- [x] 3.5 `compilar_y_previsualizar(111741531)` con `exitoso: true`; luego, en lectura fresca, buscar
  `selAgrupacion`, `selSubgrupo`, `chkOmitirParcelas` y `btnExportarExcel` en `form.json` (tipo 17, `DATASET`, orden) y en
  `form.html` (renderizados como SELECT AJAX, no `hidden`).
  - Resultado (2026-11-19): compilación OK. Orden: `selAgrupacion` (1708659, tipo 17), `selSubgrupo` (1708660,
    tipo 17), `chkOmitirParcelas` (1708661, tipo 2), `btnExportarExcel` (111748988). DATASET decodificados según
    3.1. En `form.html`: dos `selectdataset` con `<select id=...>`, `<input type="checkbox" id="chkOmitirParcelas">`.
    Eventos: `SELAGRUPACION_ONSELECTITEM` (24) → `cambiarAgrupacion(value)`, `FORM_ONLOAD` (1000, nuevo) →
    `inicializarFiltros()`, `BTNEXPORTAREXCEL_CLICK` → `exportarCatalogo()`. Notas: `mover_control` deja el
    control ANTES de `nuevoControlAnteriorId` (hubo que reordenar); "Agrupación" sale con U+FFFD en `form.html`,
    igual que los acentos de otros formularios (`movimientosfondos`), `form.json` está bien.
- [x] 3.6 Corregir la cascada (D7, EVT-04): `selSubgrupo` no muestra nada. En `eventos/111741531-FORM_SCRIPTS.js`
  reescribir `cambiarAgrupacion()` e `inicializarFiltros()` sobre `JKSelectInstances["selSubgrupo"]`: con valor,
  `filtros = { COD_AGRUPACION_ENTRA: value }`; sin valor, `filtros = {}` + `clean()`. Sin `autosearch()` y sin
  `enabled()`/`disabled()` (quitar los existentes). Código completo, releído en frío contra el original. Si la
  instancia no está disponible en `FORM_ONLOAD`, anotarlo y ajustar. `compilar_y_previsualizar(111741531)` con
  `exitoso: true` y confirmar en `form.html` que se publicó el script nuevo (prueba funcional en 4.2).
  - Resultado (2026-11-19): `cambiarAgrupacion()`/`inicializarFiltros()` reescritas sobre
    `JKSelectInstances["selSubgrupo"]`; diff contra el original: solo esas dos funciones. Compilación OK. `form.html`
    no incluye el JS de eventos (solo layout): la versión nueva se confirmó en `eventos.json` (`FORM_SCRIPTS`
    guardado 2026-11-19 19:05) y releyendo el `.js` desde el VFS.
- [x] 3.7 `modificar_control` 1708660 (`selSubgrupo`): `CAMPO_FILTRO` = `COD_AGRUPACION_ENTRA` (D7, EVT-04), enviando
  junto `DATASET`, `CAMPO_CLAVE_DATASET` y `CAMPO_DESC_DATASET`; compilar y verificar en `form.json`.
  - Resultado (2026-11-19): con la 3.6 aplicada el subgrupo seguía vacío: el filtro llegaba bien al control
    (`COD_AGRUPACION_ENTRA: 11063`) y el SP devuelve 5 filas, pero `getResultadosControlBuscador` respondía `[]`.
    La causa era que faltaba `CAMPO_FILTRO`, que sí tienen `articulos.subgrupo` y `TALONARIO_FACTURA`. Un primer
    `modificar_control` con solo `CAMPO_FILTRO` borró `DATASET`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET`; se
    restauraron en una segunda llamada con los cuatro. Compilación OK; en `form.json`: `DATASET`
    `SELECT * FROM PROC_GET_SUBGRUPO_X_AGRUPACION(@COD_AGRUPACION_ENTRA)`, clave `COD_AGRUPACION`, descripción
    `DESCRIPCION`, `CAMPO_FILTRO` `COD_AGRUPACION_ENTRA`.

## 4. Pruebas

- [x] 3.8 Spinner de descarga: `crear_control` tipo 38 (Pantalla de cargando) `spinnerExportar`, `col-md-12`, como
  `spinnerPanel` de `111741648-exportador_excel`, que se renderiza oculto. En `exportarCatalogo()` (`FORM_SCRIPTS.js`, código
  completo releído en frío): `$("#spinnerExportar").show()` antes de `WebapiJKMT.exportar` y `.hide()` en el callback
  de éxito y en el de error. `compilar_y_previsualizar` y verificar `spinnerExportar` en `form.json`/`form.html`.
  - Resultado (2026-11-19): control 1708674 `spinnerExportar` (tipo 38, orden 4). Diff del `.js`: solo el `show()` y
    los dos `hide()`. Compilación OK; en `form.html`, `<div id="spinnerExportar" style="display: none; ... position: fixed ...">`.
    `FORM_SCRIPTS` guardado 19:30.

- [x] 4.1 Testing automatizado (Playwright): `catalogos_articulos` ya está en `playwright/formularios.json`, el
  smoke genérico lo cubre; correr `npm test -- -g "catalogos_articulos"` y verificar que pasa.
  - Resultado (2026-11-19): `npm test -- -g "catalogos_articulos" --project=DESARROLLO` → 1 passed, 0 fallas
    (smoke: abre y los controles responden; no es aval funcional).
- [x] 4.2 Testing con Claude in Chrome sobre el formulario en DESARROLLO: elegir agrupación → el subgrupo se
  limpia y solo ofrece los de esa agrupación; limpiar agrupación → subgrupo limpio; "Omitir parcelas" arranca
  desmarcado y, marcado, el Excel no trae artículos de `PARCELA`; exportar con y sin filtros
  (Excel con `CONDICION_IMPUESTO_VENTA`, `IMPUESTOS` y cuentas con jerarquía); si `WebapiJKMT.exportar` no
  está publicado, verificar el `BSAlert` de no disponible. Registrar lo visto.
  - Parcial (2026-11-19, DESARROLLO, tras 3.6 y 3.7): cascada OK. Con URNAS (11063), el subgrupo ofrece solo
    URNA MADERA / MARMOL / METAL / VARIOS / URNAS - URNAS (= `PROC_GET_SUBGRUPO_X_AGRUPACION(11063)`). Limpiar la
    agrupación con la cruz deja el subgrupo vacío y `filtros = {}`. Con una agrupación elegida el campo no admite
    escribir otra: para cambiarla hay que limpiarla, así que el escenario de cambio queda cubierto por el de limpiar.
    "Omitir parcelas" arranca desmarcado. Falta: exportar con y sin filtros (descarga del Excel).
  - Exportación (2026-11-19): el desarrollador la probó con todas las combinaciones de filtros: sale bien. Pidió
    dos ajustes: `IMPUESTOS` solo con la alícuota (1.4) y spinner en la descarga (3.8).
- [x] 4.4 Reverificar en Chrome tras 1.4 y 3.8: el spinner aparece al exportar y se oculta al terminar; el
  desarrollador confirma en el Excel la columna `IMPUESTOS` con solo la alícuota.
  - Resultado (2026-11-19): el desarrollador confirmó que el spinner funciona. Pidió además la alícuota de compra y
    renombrar columnas (1.5, se reverifica en 4.5).
- [x] 4.5 Tras 1.5, el desarrollador confirma en el Excel `CONDICION_IMPUESTO`, `IMPUESTOS_COMPRAS` e
  `IMPUESTOS_VENTAS`.
  - Resultado (2026-11-19, Claude in Chrome a pedido del desarrollador): exportación con agrupación URNAS. El spinner
    se ve durante la generación y se oculta al terminar, sin errores. Chrome dejó la descarga "sin confirmar" (aviso
    del navegador por descarga HTTP, que no se aceptó desde el agente); se leyó el `.crdownload`, que es un xlsx
    válido: 143 filas, todas `AGRUPACION` URNAS (= `PROC_DATOS_ARTICULOS(11063, NULL, NULL)`), últimas columnas
    `CONDICION_IMPUESTO`, `IMPUESTOS_COMPRAS`, `IMPUESTOS_VENTAS`; 142 Gravado / `IVA 16%` / `IVA 16%` y 1 Exento sin
    impuestos.
- [x] 4.3 Verificación manual (solo lo que no cubre lo anterior): abrir el Excel descargado y confirmar con el
  desarrollador, con captura, columnas y filtrado.
  - Resultado (2026-11-19): el desarrollador confirmó columnas y filtrado (captura `workspace/Screenshot_13.png`); los
    ajustes pedidos se reverifican en 4.4.

## Workflow follow-up

- Archivar con `jkmate-archive` (comentario de cierre en la tarea #6881 y migración de los DDL aplicados).
