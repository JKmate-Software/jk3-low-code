# Tasks

Formulario: `JK3-ADA/Forms/1111210215-ImportarCartola/` (`abm/ImportarCartola`). Scripts:
`db-scripts/ImportarCartola/` (ISO-8859-1). Antes de tocar el formulario, leer su `AGENTS.md`.

## 1. Base de datos

- [ ] 1.1 Extraer el DDL actual de `PROC_IMPORT_CARTOLA` (con `extract_ddl` de `jk3-DESARROLLO` o
  `SELECT` sobre `RDB$PROCEDURE_SOURCE`/`RDB$PROCEDURE_PARAMETERS`), envuelto en `SET TERM`, a
  `db-scripts/ImportarCartola/rollback/02-PROC_IMPORT_CARTOLA-rollback.sql` (ISO-8859-1). Verificar
  que `partir-sql.ps1` lo parta en 1 sentencia y que tenga la firma actual (4 entradas,
  `RESULTADO SMALLINT`, `MENSAJE_ERROR VARCHAR(100)`).
- [ ] 1.2 Aplicar con confirmación (`jkmate-apply`)
  `db-scripts/ImportarCartola/pendientes/01-PRV_LEER_LINEAS_CARTOLA.sql`. Verificar con `SELECT`
  sobre `PRV_LEER_LINEAS_CARTOLA(11, <texto>)` (formato 11 de DESARROLLO: FECHA 1, CONCEPTO 2,
  SERIAL 3, DEBE 4, HABER 5):
  - la línea `5/1/2026;Transf.;123;;150000` devuelve `DEBE = 150000` (crédito) y `HABER` nulo o 0:
    la celda vacía no corre las columnas (F-01);
  - una descripción de 60 caracteres llega completa en `CONCEPTO`.
- [ ] 1.3 Aplicar `pendientes/02-PROC_IMPORT_CARTOLA.sql` (mismo grupo de confirmación que 1.2 y
  1.4, con su respaldo de 1.1). Verificar sobre un período abierto de prueba de DESARROLLO sin
  conciliaciones:
  - importa el texto de 1.2 con `RESULTADO = 1`, `LINEAS` y totales correctos, y
    `CARTOLAS_BANCOS.GLOSA` con los primeros 20 caracteres (F-02);
  - un período cerrado devuelve `RESULTADO = 0` con el mensaje de período cerrado, sin borrar nada;
  - limpiar después lo importado en la prueba (`DELETE` del período de prueba en
    `CARTOLAS_BANCOS`/`SEMI_CARTOLAS_BANCOS`, como datos de prueba en
    `db-scripts/ImportarCartola/datos-prueba/`).
- [ ] 1.4 Aplicar `pendientes/03-PROC_LIST_VISTA_PREVIA_CARTOLA.sql`. Verificar con el texto de 1.2:
  primeras líneas con `DEBITO`/`CREDITO` en el idioma del banco, totales, `LINEAS_FUERA_PERIODO`
  con una fecha fuera del extracto, `BANCO_DISTINTO` con un formato de otro banco, y la fila con
  `RESULTADO = 0` cuando no se lee ninguna línea.
- [ ] 1.5 Webservices con `crear_webservice_desde_procedure` (formulario 1111210215):
  `PROC_LIST_VISTA_PREVIA_CARTOLA` (nuevo) y `PROC_GET_FOR_CART_BANC_X_BANCO` (reutiliza si existe;
  el SP no cambia). Verificar parámetros con `consultar_parametros_webservice` y que el webservice
  `PROC_IMPORT_CARTOLA` (111121203, `SELECT *`) devuelva las salidas nuevas.

## 2. Estructura del formulario

- [ ] 2.1 Foto de la versión vigente de cada control (`PROCESOS_SISTEMAS_CONTROLES`, última
  `COD_MODIFICACION`) para compararla en la 2.6.
- [ ] 2.2 Rótulos con `modificar_control` (design D4): `ddlCuentasDeFondos` "Cuenta bancaria",
  `ddlConciliaciones` "Período a conciliar", `ddlFormatoBanco` "Formato del banco", `archivo`
  "Archivo de la cartola", `lblNombreArchivo` "Archivo elegido", `CONTROL_FORM_111121437` "Importar";
  anchos con `RESPONSIVE`.
- [ ] 2.3 Con `crear_control`: HTMLBOX de estilos (`.icb-*`), guía `ayudaImportarCartola`,
  encabezados `secCuentaPeriodo`, `secArchivoBanco`, `secVistaPrevia`, botón `btnVistaPrevia`
  "Vista previa", HTMLBOX `resumenCartola` y SELGRID `GRILLA_VISTA_PREVIA`. Acentos como entidades.
- [ ] 2.4 Columnas de `GRILLA_VISTA_PREVIA` con `agregar_columna_grilla`: `NRO_LINEA` "Línea",
  `FECHA` "Fecha", `CONCEPTO` "Descripción", `DEBITO` "Débito (cargo)" y `CREDITO` "Crédito (abono)"
  con `CLASE = jk_Numero` (GRID-02), `COD_MOVIMIENTO_BANCO` "Nº de operación", `FUERA_PERIODO`
  "Fuera del período".
- [ ] 2.5 Ordenar según design D4 fijando `ORDEN` con `modificar_control` (no `mover_control`).
- [ ] 2.6 Comparar cada control preexistente con la foto de la 2.1 y restaurar lo que se haya
  perdido (`INT_VAR*`, `SELECCION`, `BUSCADOR`, `CLASE`, `DATASET`).
- [ ] 2.7 `compilar_y_previsualizar` (`exitoso: true`) y verificación en frío de `form.json`
  (rótulos, controles nuevos, columnas) y `form.html` (orden de secciones, `divGrilla` y
  `claudesantarosa` al final).

## 3. Eventos

- [ ] 3.1 `eventos/1111210215-FORM_SCRIPTS.js`: archivo completo y relectura contra el original
  (design D5). Nuevas `leerArchivoCartola` (única puerta de lectura del archivo: devuelve el texto
  por líneas; ahí se sumará Excel en el próximo change), `limpiarCsv(texto, separador)`, `verVistaPrevia`,
  `mostrarResumenCartola`, `importarCartola`; `GrabarFormatoCartola` reemplazada (comentada con
  fecha); `alert` → `BSAlert` en el camino con formato; el camino antiguo sin cambios. Textos con
  acento como entidades HTML.
- [ ] 3.2 Reescribir `CONTROL_FORM_111121392_CHANGE.js` (archivo) para leer con `TextDecoder`
  (UTF-8 y, si no es válido, Windows-1252) y limpiar la vista previa. Verificar con un archivo UTF-8
  con "Depósito" y otro ANSI.
- [ ] 3.3 Crear con `crear_evento_control` el `onSelectItem` de `ddlFormatoBanco` (tipo 17,
  confirmado en `relaciones_controles`) que guarde el separador del formato y limpie la vista previa.
  Reescribir `DDLCONCILIACIONES_ONSELECTITEM.js` con `BSAlert` en el error.
- [ ] 3.4 Crear el `click` de `btnVistaPrevia` → `verVistaPrevia()`; reescribir
  `CONTROL_FORM_111121437_CLICK.js` → `importarCartola()`. Verificar los escenarios de "Vista previa
  sin grabar", "Avisos antes de importar" e "Importar exige formato" del spec.
- [ ] 3.5 `compilar_y_previsualizar` y verificación en frío de los eventos nuevos en `form.json`.

## 4. Ayuda y documentación

- [ ] 4.1 `ayudaFormatoCartola` (formulario 100841252), con `modificar_control`: quitar la nota de
  rodeos (códigos repetidos en todas las filas, celdas vacías con 0, descripción de hasta 20
  caracteres). Compilar 100841252 y verificar en frío.
- [ ] 4.2 `tutorial-conciliacion-bancaria.md` §4 (Importar Cartola): pantalla nueva, vista previa,
  avisos, mensajes; quitar los rodeos ya resueltos. `auditoria-conciliacion-bancaria.md`: §12 "Paso
  3" con F-01, F-02, F-08, F-09, F-12, F-15 (y F-04 parcial), F-16, F-20, I-01 (ya resuelto por el
  sync) e I-02.

## 5. Testing

- [ ] 5.1 **Testing automatizado (Playwright):** si el formulario está en
  `playwright/formularios.json` (1111210215), lo cubre el smoke genérico; correr
  `npm test -- -g "ImportarCartola"` desde el toolchain de Playwright (ver `playwright/README.md`;
  nunca `npm install` sobre `Z:`). Si no está, agregarlo al manifiesto.
- [ ] 5.2 **Verificación manual** (reglas de negocio y layout), con confirmación del desarrollador:
  - vista previa de un archivo real con el formato correcto: líneas y totales coinciden con la
    cartola del banco;
  - importación del mismo archivo: mensaje con líneas y totales, y movimientos visibles en Pre
    Conciliaciones;
  - un archivo con celdas de cargo vacías se importa sin columnas corridas;
  - aviso de líneas fuera del período y de formato de otro banco;
  - período con movimientos conciliados: mensaje claro, sin borrar nada.

## Workflow follow-up

- Archivar con `jkmate-archive` cuando el desarrollador apruebe la verificación.
- Despliegue en FUTURO testing: script con `PRV_LEER_LINEAS_CARTOLA`, `PROC_IMPORT_CARTOLA` y
  `PROC_LIST_VISTA_PREVIA_CARTOLA` (en testing ya se migró `NUMERO_COLUMNA = ORDEN`).
- Próximo change pedido por el desarrollador: importar Excel con formato (configurar uno juntos a
  partir del que ya tiene preparado en formatos de cartola). Punto de extensión: `leerArchivoCartola`.
- Siguiente paso del plan: Pre Conciliación y reportes sin cruces Debe/Haber.
