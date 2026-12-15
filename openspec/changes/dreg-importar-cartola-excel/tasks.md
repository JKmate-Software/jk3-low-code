# Tasks

Formulario: `JK3-ADA/Forms/1111210215-ImportarCartola/` (`abm/ImportarCartola`); guía de
`JK3-ADA/Forms/100841252-formatos_cartolas_bancos/`. Scripts: `db-scripts/ImportarCartola/`
(ISO-8859-1). Leer el `AGENTS.md` de cada formulario antes de tocarlo. Parte de los artefactos de
`dreg-importar-cartola-entendible` (sin archivar): este change se archiva después de aquel.

## 1. Base de datos

- [x] 1.1 Extraer el DDL vigente de `PRV_LEER_LINEAS_CARTOLA`, `PROC_IMPORT_CARTOLA` y
  `PROC_LIST_VISTA_PREVIA_CARTOLA` (`RDB$PROCEDURE_SOURCE` + parámetros por `firebird-desarrollo`,
  o `extract_ddl`), envuelto en `SET TERM`, a
  `db-scripts/ImportarCartola/rollback/0N-<SP>-rollback.sql` (ISO-8859-1). Verificar que
  `partir-sql.ps1` dé 1 sentencia por archivo y que coincidan con
  `aplicados/20261118-0N-*.sql`.
- [x] 1.2 Aplicar con confirmación (`jkmate-apply`)
  `db-scripts/ImportarCartola/pendientes/01-PRV_LEER_LINEAS_CARTOLA.sql`. Verificar con `SELECT`
  sobre `PRV_LEER_LINEAS_CARTOLA(11, <texto>)` (formato 11: fecha sin separador, `DDMMAAAA`) que la
  línea `02112026;A;1;2750;` da `SIN_FECHA = 0`, la línea `;;;92448000;` da `SIN_FECHA = 1`, y que
  con el formato 10 (sin `FECHA`) todas dan `SIN_FECHA = 0`.
- [x] 1.3 Aplicar `pendientes/02-PROC_IMPORT_CARTOLA.sql` (mismo grupo que 1.2 y 1.4). Verificar en
  un período abierto de prueba que el texto de 1.2 graba solo la línea con fecha, `LINEAS = 1`,
  `LINEAS_SIN_FECHA = 1` y totales sin el importe de la línea sin fecha; limpiar con un script de
  `datos-prueba/`.
- [x] 1.4 Aplicar `pendientes/03-PROC_LIST_VISTA_PREVIA_CARTOLA.sql`. Verificar con el mismo texto:
  la línea sin fecha no aparece ni suma, `LINEAS_SIN_FECHA = 1`; con un texto solo de líneas sin
  fecha, `RESULTADO = 0` con "Con este formato ninguna línea del archivo tiene fecha". Confirmar con
  `consultar_parametros_webservice`/una llamada que los webservices `PROC_IMPORT_CARTOLA` y
  `PROC_LIST_VISTA_PREVIA_CARTOLA` (`SELECT *`) devuelven `LINEAS_SIN_FECHA`.

## 2. Función Externa

- [x] 2.1 Crear `LEER_EXCEL_CARTOLA` con `crear_funcion_externa` y el código de
  `openspec/changes/dreg-importar-cartola-excel/funcion-externa/LEER_EXCEL_CARTOLA.cs`. Releer con
  `leer_funcion_externa` y comparar contra el archivo (código completo).
- [x] 2.2 Pedir al desarrollador que reinicie el webservice de DESARROLLO y verificar desde
  `abm/ImportarCartola` (consola del navegador o Claude in Chrome) que
  `WebserviceJKMT.FuncionExterna("LEER_EXCEL_CARTOLA", {CONTENIDO, SEPARADOR: ";"})` devuelve
  `RESULTADO = 1` y 64 filas con `LIBRO BCO CONTI AL 15-11.xls` y con su copia `.xlsx`, y
  `RESULTADO = 0` con mensaje con un `.csv`. Si `.xlsx` no compila o falla por referencias, pausar y
  proponer el plan B del design (ClosedXML para `.xlsx`).
  - 2026-11-19: webservice reiniciado por el desarrollador; importó `.xls` (Sudameris) y `.xlsx` desde
    la pantalla y quedaron bien. Un `.csv` no llega a la función (la pantalla reconoce el Excel por sus
    bytes); el caso de archivo que no es Excel quedó probado localmente (`RESULTADO = 0` con mensaje).

## 3. Pantalla de Importar Cartola

- [x] 3.1 `eventos/1111210215-FORM_SCRIPTS.js` (archivo completo, relectura en frío contra el
  original y `node --check`): global `archivoExcel`; `leerArchivoCartola` detecta Excel por los
  primeros bytes y guarda el base64; `prepararTextoCartola(alTerminar)` convierte con
  `LEER_EXCEL_CARTOLA` y `separadorFormato` (reutiliza si no cambió); `datosParaImportar` acepta
  Excel; `verVistaPrevia` y `ejecutarImportacion` convierten antes de llamar a los SPs;
  `mostrarResumenCartola` y `ejecutarImportacion` informan `LINEAS_SIN_FECHA`; `importarCartola`
  sin formato y con Excel avisa con `BSAlert`. Errores de la función con `BSAlert` (callback de
  error y `RESULTADO != 1`). Acentos como entidades HTML.
- [x] 3.2 `eventos/1111210215-111121392-CONTROL_FORM_111121392_CHANGE.js` (archivo completo):
  limpiar `archivoExcel` al cambiar de archivo; el resto sin cambios. Relectura en frío.
- [x] 3.3 `ayudaImportarCartola` con `modificar_control`: "el archivo que descargaste del banco
  (CSV, TXT o Excel .xls/.xlsx)" y aviso de que las líneas sin fecha (totales) no se importan.
- [x] 3.4 `compilar_y_previsualizar` de 1111210215 (`exitoso: true`) y verificación en frío en
  `form.json`/`form.html` del texto de la guía y de los eventos.

## 4. Circuito de prueba y guía de formatos

- [x] 4.1 Mostrar y aplicar con confirmación (datos de prueba, fuera del grupo de `pendientes/`)
  `db-scripts/ImportarCartola/datos-prueba/alta-prueba-libro-continental-excel.sql`. Verificar con
  `SELECT` que el formato tiene 6 filas en `DET_FORMATOS_CARTOLAS_BANCOS` y que el período quedó
  abierto, y con `PROC_LIST_VISTA_PREVIA_CARTOLA` sobre el texto convertido del archivo (salida de
  2.2): `TOTAL_LINEAS = 61`, `LINEAS_SIN_FECHA = 2`, `LINEAS_FUERA_PERIODO = 0`, `BANCO_DISTINTO = 0`.
- [x] 4.2 `ayudaFormatoCartola` (formulario 100841252) con `modificar_control`: sección "Formato para
  Excel" (columna 1 = A, separador cualquiera, decimal `.`, fecha `DMA` con `/`, las filas sin fecha
  se ignoran). `compilar_y_previsualizar` de 100841252 y verificación en frío del HTMLBOX.
- [x] 4.3 Documentación: `tutorial-conciliacion-bancaria.md` §3 (formato para Excel) y §4 (importar
  Excel, líneas sin fecha) y `auditoria-conciliacion-bancaria.md` §12 (Excel y líneas sin fecha;
  hallazgo: formatos legados sin separador de fecha con días de un dígito).

## 5. Testing

- [ ] 5.1 **Testing automatizado (Playwright):** 1111210215 y 100841252 están en
  `playwright/formularios.json`: los cubre el smoke genérico. Correr
  `npm test -- -g "ImportarCartola"` y `npm test -- -g "formatos_cartolas_bancos"` desde el
  toolchain de Playwright (ver `playwright/README.md`; nunca `npm install` sobre `Z:`).
- [x] 5.2 **Testing con Claude in Chrome** (si está disponible; si no, queda en 5.3): en
  `abm/ImportarCartola`, cuenta 1073742464, período de prueba, formato "PRUEBA EXCEL - LIBRO BANCO
  CONTINENTAL", elegir `LIBRO BCO CONTI AL 15-11.xls` → Vista previa (20 líneas, 61 movimientos,
  aviso de 2 líneas sin fecha).
  - 2026-11-19: Claude in Chrome no disponible en la sesión; queda cubierto por 5.3.
- [x] 5.3 **Verificación manual** con confirmación del desarrollador (captura o descripción):
  - vista previa e importación del Excel de prueba sin modificarlo: 61 movimientos, débitos y
    créditos coinciden con las columnas HABER y DEBE del libro (sin las filas de totales);
  - el mismo archivo guardado como `.xlsx` da el mismo resultado;
  - un CSV existente sigue importando igual;
  - movimientos visibles en Pre Conciliaciones del período de prueba;
  - limpiar con `datos-prueba/limpiar-prueba-libro-continental-excel.sql` cuando el desarrollador lo
    indique.
  - 2026-11-19, avance: el desarrollador aclaró que el Libro Banco no era una cartola y se armó un
    segundo circuito con un extracto real (`SUDAMERIS AQP AL 18.xls`, formato 13, período 723,
    `datos-prueba/alta-prueba-sudameris-excel.sql`). Confirmado por el desarrollador ("ya importó y
    quedó súper bien") y validado en la base: 29 movimientos del 02/11 al 18/11/2026, créditos
    584.803.850 en `DEBE`, débitos 546.741.108 en `HABER`, saldo inicial + movimientos = saldo
    contable del extracto (44.659.214), 29 referencias. En la prueba aparecieron y se corrigieron dos
    errores de `FORM_SCRIPTS`: un error al dibujar la grilla cortaba la importación (ahora se avisa y
    sigue) y `ocultarSeleccion` después de `llenarGrilla` fallaba ("f[0] is undefined"; ahora la
    grilla se arma sin la columna de selección). No borrar los datos de prueba (pedido del
    desarrollador). El `.xlsx` también quedó bien (desarrollador). El CSV no se volvió a probar a
    pedido del desarrollador (camino sin cambios). Pre Conciliaciones del período 723 no se revisó.

## Workflow follow-up

- Archivar `dreg-importar-cartola-entendible` antes que este change (la capability
  `ImportarCartola/importacion-cartola-con-formato` nace allí).
- Enviar `LEER_EXCEL_CARTOLA` al VCS central (`enviar_funcion_externa_vcs`) cuando el desarrollador
  lo decida.
- Despliegue en FUTURO testing: SPs de ambos changes + Función Externa + reinicio del webservice.
