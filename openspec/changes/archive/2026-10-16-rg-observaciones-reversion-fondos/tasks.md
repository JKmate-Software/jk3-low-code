## 1. Base de datos

- [x] 1.1 Antes de aplicar, guardar el DDL vigente de `PROC_SET_REVERTIR_MOV_FONDO_JK3`,
  `PROC_GET_MOV_FONDOS_X_CODIGO` y `PROC_MOVIMIENTOS_REVERSION` (`extract_ddl`) como rollback y
  confirmar que no cambió respecto de la base usada en los scripts (2026-10-16).
- [x] 1.2 Columnas `OBSERVACIONES` si faltan:
  `db-scripts/RevertirMovimientosFondos/pendientes/01_add_observaciones_movimientos_fondos.sql`.
  Verificar con `RDB$RELATION_FIELDS` que `MOVIMIENTOS_FONDOS.OBSERVACIONES` y
  `SEMI_MOVIMIENTOS_FONDOS.OBSERVACIONES` existen.
- [x] 1.3 Lógica de grabado de la observación:
  `db-scripts/RevertirMovimientosFondos/pendientes/02_proc_set_revertir_mov_fondo_jk3.sql`.
  Verificar con `extract_ddl` que la firma (entradas y salidas) es idéntica a la anterior y que el
  cuerpo usa `:POBSERVACIONES` en los dos `INSERT INTO MOVIMIENTOS_FONDOS`, en
  `SEMI_MOVIMIENTOS_FONDOS` y en el `INSERT INTO CHEQUES`.
- [x] 1.4 Campo de salida en la consulta de movimiento:
  `db-scripts/ver_movimientos_fondos/pendientes/proc_get_mov_fondos_x_codigo_observaciones.sql`.
  Verificar con `SELECT * FROM PROC_GET_MOV_FONDOS_X_CODIGO(<cod real>)` que trae `OBSERVACIONES` y
  los campos de siempre.
- [x] 1.5 Campo de salida en el listado de reversiones:
  `db-scripts/consultas_reversiones/pendientes/proc_movimientos_reversion_observaciones.sql`.
  Verificar con `SELECT * FROM PROC_MOVIMIENTOS_REVERSION(<desde>, <hasta>, NULL, NULL)` que trae
  `OBSERVACIONES`.

## 2. RevertirMovimientosFondos (1111210262)

- [x] 2.1 Editar `JK3-ADA/Forms/1111210262-RevertirMovimientosFondos/eventos/1111210262-FORM_SCRIPTS.js`,
  función `revertirMovimientoFondo()`: sacar el armado de `dtsP.POBSERVACIONES` del bloque
  `if (existePrecompilador('PRJ_MEXICO'))` (comentando las líneas viejas con fecha, sin borrarlas) y
  armarlo después de ese bloque con `$("#txtObservaciones").val().trim()`, omitiendo el campo si
  queda vacío. La validación de `selMotivoCancelacion` y `PCOD_CFDI_MOTIVO_CANCEL_COMP` quedan como
  están. Escribir el archivo completo y releerlo en frío contra el original (no debe faltar ninguna
  otra función).
- [x] 2.2 `compilar_y_previsualizar` del formulario 1111210262; esperar `exitoso: true` y confirmar
  con lectura fresca que `form.html` incluye el nuevo armado de `POBSERVACIONES` fuera del bloque
  `PRJ_MEXICO`.

## 3. ver_movimientos_fondos (100841265)

- [x] 3.1 Verificar que el formulario está tomado para edición por el desarrollador y montado en
  `JK3-ADA/Forms/100841265-ver_movimientos_fondos/` (no usar `tomar_formulario_inspeccion`: deja el
  formulario en solo lectura) y leer su `AGENTS.md`.
- [x] 3.2 `crear_control` tipo 6 (texto solo lectura) con `ID` `OBSERVACIONES_RESULT`, título
  "Observaciones", padre `CONTROL_FORM_100843955`, `RESPONSIVE` `col-md-12`, `ORDEN` 14.
- [x] 3.3 Editar `eventos/...-FORM_SCRIPTS.js`, función `cargarMovimientoFondo()`: agregar
  `$('#OBSERVACIONES_RESULT').val(resultado[0].OBSERVACIONES || "");` junto a las demás
  asignaciones. Escribir el archivo completo y releerlo en frío contra el original.
- [x] 3.4 `compilar_y_previsualizar` del formulario 100841265; esperar `exitoso: true` y buscar
  `OBSERVACIONES_RESULT` en `form.json` (padre y `ORDEN`) y en `form.html` (input de solo lectura).

## 4. consultas_reversiones (111741693)

- [x] 4.1 Verificar que el formulario está tomado para edición y montado en
  `JK3-ADA/Forms/111741693-consultas_reversiones/` (no `tomar_formulario_inspeccion`) y leer su `AGENTS.md`.
- [x] 4.2 `agregar_columna_grilla` en `grillita` (1117412098): `CAMPO` `OBSERVACIONES`, título
  "Observaciones", visible, no editable, `POSICION` 12 (el `ORDEN` de una columna es interno y lo
  asigna la tool; la oculta `COD_MOVIMIENTO_FONDO` pasa a `POSICION` 13 para no duplicar).
- [x] 4.3 Editar el evento `CONTROL_FORM_1117412096_CLICK` (`btnConsultar`): antes de llenar la
  grilla, normalizar `OBSERVACIONES` nulo a `""` en cada fila. Escribir el código completo y
  releerlo en frío contra el original.
- [x] 4.4 `compilar_y_previsualizar` del formulario 111741693; esperar `exitoso: true` y buscar la
  columna `OBSERVACIONES` en `form.json` (dentro de `grillita`) y en `form.html`.

## 5. Prueba integrada (datos reales de DESARROLLO)

- [x] 5.1 Revertir un movimiento real con talonario y observación "Prueba #6355": verificar en BD que
  el movimiento de reversión tiene `OBSERVACIONES = 'Prueba #6355'`.
  (2026-10-16: probado con P-0001-00800008 → reversión R-0001-12345679, `COD_MOVIMIENTO_FONDO`
  1075051886, `OBSERVACIONES = 'Prueba reversión 16/01/2026'`.)
- [x] 5.2 Revertir un movimiento con cheque propio y "Anular cheque" tildado, con observación:
  verificar `SEMI_MOVIMIENTOS_FONDOS.OBSERVACIONES` y que el cheque reinsertado queda
  `<obs. previa> - <texto>` (o solo el texto).
  (2026-10-16, usuario TLOPEZ: P-0008-00001620 → R-0001-12345683 `1075051890`, `OBSERVACIONES =
  'Prueba 5.2 #6355'`; `SEMI_MOVIMIENTOS_FONDOS` del original con la misma observación; cheque
  4459914 (`86923`) Anulado con `'6004 - TRESMA S.A. - Prueba 5.2 #6355'`. Intentos previos
  `1075051887` y `1075051889` revirtieron por error `1074925360`, homónimo sin cheque.)
- [x] 5.3 Revertir sin observación con "Anular cheque": verificar que el cheque reinsertado sigue
  terminando en `' Reinsertado al Revertir'` y `OBSERVACIONES` del movimiento queda NULL.
  (2026-10-16, usuario TLOPEZ: P-0002-07943357 → R-0001-12345681 `1075051888`, `OBSERVACIONES`
  NULL; cheque 4459909 (`86901`) = `'1501- CBVP -  Reinsertado al Revertir'`, Anulado;
  `SEMI_MOVIMIENTOS_FONDOS.OBSERVACIONES` NULL.)
- [x] 5.4 Abrir la reversión de 5.1 en `ver_movimientos_fondos` y verificar que
  `OBSERVACIONES_RESULT` muestra el texto (BLOB serializado como texto por
  `getMovimientoFondosXCodigo`); abrir un movimiento sin observación y verificar que el campo queda
  vacío.
- [x] 5.5 Consultar en `consultas_reversiones` el rango de 5.1: la columna "Observaciones" muestra el
  texto en esa fila y vacío (sin "null") en las anteriores.

## 6. Testing automatizado (Playwright)

- [x] 6.1 `RevertirMovimientosFondos` y `ver_movimientos_fondos` ya están en
  `playwright/formularios.json`: correr `npm test -- -g "RevertirMovimientosFondos"` y
  `npm test -- -g "ver_movimientos_fondos"` y verificar que el smoke genérico pasa.
  (2026-10-16: el smoke sale en rojo en ambos con `pageerror: $ is not defined` al cargar;
  formularios no tocados pasan. Abiertos a mano con la consola, el desarrollador confirmó que no
  hay errores y las pruebas del grupo 5 funcionaron: falla del ritual smoke, no del change. La
  suite sin filtro de archivo no carga por `visualizacion_datos_contratos_ss2.spec.js:18`
  (`loadConfig is not a function`), ajeno al change.)
- [x] 6.2 `consultas_reversiones` no está en `playwright/formularios.json`: sin cobertura
  automatizada; queda cubierto por 5.5.

## 7. Verificación manual

- [x] 7.1 Con el desarrollador (captura o descripción de lo visto): ubicación y ancho del campo
  "Observaciones" en "Resultados de Búsqueda" de `ver_movimientos_fondos` y de la columna en
  `grillita` con un texto largo.
  (2026-10-16, confirmado por el desarrollador: el campo ocupa todo el ancho del contenedor, la
  observación se ve claramente y el tamaño permite ver observaciones extensas.)
