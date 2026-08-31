## 1. Base de datos: tabla de staging y stored procedures

- [x] 1.1 Redactar el script `CREATE TABLE SEMI_USR_EMP_VEND` (nombre abreviado por el límite de 31 caracteres de Firebird 3.0 — el literal `SEMI_USUARIOS_EMPLEADOS_VENDEDORES` no entra; ver nota en el script) (columnas de la hoja "Planilla imp" con los `COD_*` ya resueltos, más `MENSAJE_ERROR`, `COD_DOMICILIO_GENERADO`, `COD_EMPLEADO_GENERADO`, `COD_USUARIO_GENERADO`, `COD_VENDEDOR_GENERADO`) y registrado con `agregar_script_sql_pedido` (pedido 8, no se ejecutó DDL directo).
- [x] 1.2 Redactar el script `CREATE PROCEDURE PROC_VAL_SEMI_USR_EMP_VEND` (recorre `SEMI_USR_EMP_VEND`, valida códigos de catálogo y campos obligatorios, graba `MENSAJE_ERROR`) y registrado con `agregar_script_sql_pedido` (pedido 8).
- [x] 1.3 Redactar el script `CREATE PROCEDURE PROC_INS_USR_EMP_VEND` (procesa filas con `MENSAJE_ERROR` vacío: Domicilio → Empleado → Usuario → Vendedor → cierres circulares → `USUARIOS_PERFILES_SEGURIDAD`, autogenerando `LEGAJO` de Empleado y de Vendedor, sin transacción autónoma por fila (todo el lote comparte la transacción de la llamada), y grabando los `*_GENERADO` en la fila de staging) y registrado con `agregar_script_sql_pedido` (pedido 8).
- [x] 1.4 Redactar el script `CREATE PROCEDURE PROC_LIST_RES_USR_EMP_VEND` (nombre abreviado por el límite de Firebird 3.0; el literal `PROC_LIST_RES_USR_EMP_VEND` de 38 caracteres no entra) (SUSPEND de solo lectura sobre `SEMI_USR_EMP_VEND` con los campos representativos para `grillaResultados`) y registrado con `agregar_script_sql_pedido` (pedido 8).
- [x] 1.5 Solicitar la ejecución de los scripts registrados sobre la base de la instancia (según el flujo habitual de pedidos) y confirmar que los 4 objetos quedaron creados.

## 2. Webservices

- [x] 2.1 Crear (o identificar si ya existe uno reutilizable) un procedure/webservice de inserción fila a fila en `SEMI_USUARIOS_EMPLEADOS_VENDEDORES`, y publicarlo con `crear_webservice_desde_procedure`. (No existía uno reutilizable; se redactó `PROC_INS_SEMI_USR_EMP_VEND` siguiendo el patrón de `PROC_SET_IMPORTA_MOV_FONDO_CC`, ver script 05 en `db-scripts/`.)
- [x] 2.2 Crear un webservice sobre `PROC_VAL_SEMI_USR_EMP_VEND` con `crear_webservice_desde_procedure`.
- [x] 2.3 Crear un webservice sobre `PROC_INS_USR_EMP_VEND` con `crear_webservice_desde_procedure`.
- [x] 2.4 Crear un webservice sobre `PROC_LIST_RES_USR_EMP_VEND` con `crear_webservice_desde_procedure`.
- [x] 2.5 Linkear los 4 webservices al formulario 111741698 con `linkear_webservice_formulario`. (Quedaron linkeados en la misma llamada de `crear_webservice_desde_procedure`.)
- [x] 2.6 (Gap detectado al implementar 4.2) Crear `PROC_LIST_SEMI_USR_EMP_VEND` (SELECT de solo lectura sobre `SEMI_USR_EMP_VEND`, columnas de `grillaDatosImportacion` + `MENSAJE_ERROR`) y su webservice — necesario para refrescar `grillaDatosImportacion` tras Cargar archivo y tras Validar, ya que `PROC_VAL_SEMI_USR_EMP_VEND` no devuelve filas.

## 3. Formulario: controles

- [x] 3.1 Crear el control `HTMLBOX` con el `<script src="//cdn.jsdelivr.net/npm/xlsx/dist/xlsx.full.min.js">` (mismo patrón que `abm/importacion_movimientos_fondos`) con `crear_control`. (ID 1117412156)
- [x] 3.2 Crear el control `INPUT FILE` (`inputFileToLoad`) con `crear_control`. (ID 1117412157)
- [x] 3.3 Crear el control `BUTTON` "Cargar archivo" (`btnCargarArchivo`) con `crear_control`. (ID 1117412158)
- [x] 3.4 Crear el control `SELGRID` "Datos a importar" (`grillaDatosImportacion`) con `crear_control`, agregando sus columnas (incluida `MENSAJE_ERROR`) con `agregar_columna_grilla`. (ID 1117412159; subset representativo de 11 columnas acordado con el desarrollador, ver spec.md actualizado)
- [x] 3.5 Crear el control `BUTTON` "Validar" (`btnValidar`) con `crear_control`. (ID 1117412160)
- [x] 3.6 Crear el control `BUTTON` "Guardar" (`btnGuardar`) con `crear_control`. (ID 1117412161)
- [x] 3.7 Crear el control `SELGRID` "Resultados" (`grillaResultados`) con `crear_control`, agregando sus columnas representativas con `agregar_columna_grilla`. (ID 1117412162; columnas = RETURNS exacto de PROC_LIST_RES_USR_EMP_VEND)
- [x] 3.8 Compilar y previsualizar con `compilar_y_previsualizar`, y releer `form.json`/`form.html` en frío para confirmar la estructura de controles creada. (Verificado también vía `obtener_estado_formulario`)

## 4. Formulario: eventos y lógica cliente

- [x] 4.1 Crear el evento `BTNCARGARARCHIVO_CLICK` con `crear_evento_control`: parsear con SheetJS únicamente la hoja "Planilla imp" del archivo seleccionado en `inputFileToLoad`, y por cada fila de datos invocar el webservice de inserción (tarea 2.1) contra `SEMI_USUARIOS_EMPLEADOS_VENDEDORES`; al finalizar, refrescar `grillaDatosImportacion`. (Refresco vía `PROC_LIST_SEMI_USR_EMP_VEND`, tarea 2.6)
- [x] 4.2 Crear el evento `BTNVALIDAR_CLICK` con `crear_evento_control`: invocar el webservice de `PROC_VAL_SEMI_USR_EMP_VEND` y refrescar `grillaDatosImportacion`. (Refresco vía `PROC_LIST_SEMI_USR_EMP_VEND`, tarea 2.6)
- [x] 4.3 Crear el evento `BTNGUARDAR_CLICK` con `crear_evento_control`: invocar el webservice de `PROC_INS_USR_EMP_VEND`, luego el webservice de `PROC_LIST_RES_USR_EMP_VEND`, y llenar `grillaResultados` con la respuesta.
- [x] 4.4 Compilar y previsualizar con `compilar_y_previsualizar`, y releer `form.json`/`form.html` en frío para confirmar los eventos creados. (Confirmado en eventos.json y form.json/EVENTOS)

## 5. Testing automatizado (Playwright)

- [x] 5.1 Crear `playwright/specs/importar_usuarios_empleados_vendedores.spec.js` con el caso: cargar un `.xlsx` de prueba válido y verificar que `grillaDatosImportacion` muestra las filas cargadas con `MENSAJE_ERROR` vacío.
- [x] 5.2 Agregar el caso: el archivo de prueba incluye hojas de catálogo adicionales y se confirma que no afectan la cantidad de filas cargadas (solo se lee "Planilla imp").
- [x] 5.3 Agregar el caso: click en "Validar" sobre un lote con una fila con código de catálogo inexistente y verificar que esa fila muestra `MENSAJE_ERROR` en la grilla.
- [x] 5.4 Agregar el caso: click en "Validar" sobre un lote con una fila con un campo obligatorio vacío y verificar que esa fila muestra `MENSAJE_ERROR` en la grilla.
- [x] 5.5 Agregar el caso: click en "Guardar" sobre un lote validado y verificar que `grillaResultados` muestra alta exitosa para las filas sin error, y el mensaje de error para las filas salteadas.

  Los 5 casos quedaron como `test.step` de un único test (flujo secuencial cargar→validar→guardar
  sobre el mismo lote). Corriendo el spec contra DESARROLLO se encontraron y corrigieron 3 bugs
  reales (no de la spec, de la implementación de tareas anteriores):
  - Los 4 webservices sin parámetros (2.1, 2.2, 2.3, 2.6) se autogeneraron con `SELECT * FROM PROC_X()`
    (paréntesis vacíos), que Firebird rechaza. Corregido a `SELECT * FROM PROC_X` sin paréntesis.
  - `PROC_VAL_SEMI_USR_EMP_VEND` y `PROC_INS_USR_EMP_VEND` no tenían `SUSPEND` (no eran
    "seleccionables"), así que el webservice no podía devolver `RESULTADO`/`MENSAJE_ERROR` al
    cliente. Se agregó `SUSPEND` al final de ambos (script 07 en `db-scripts/`), sin tocar la lógica.
  - Fixture de test con `NRO_DOCUMENTO` de 13 dígitos desbordaba `VENDEDOR.NRO_DOCUMENTO` (INTEGER)
    al hacer `CAST` — bug del propio spec, corregido acotando el número de documento generado.
  Spec corrido con: `node <repo>/node_modules/@playwright/test/cli.js test --config=playwright/playwright.config.js specs/importar_usuarios_empleados_vendedores.spec.js` → 1 passed.

## 6. Verificación manual

- [ ] 6.1 Testing con Claude in Chrome: cargar el Excel real de la plantilla del cliente (con datos de ejemplo) contra una instancia local, ejecutar Cargar → Validar → Guardar, y confirmar visualmente (captura) que se crean los registros esperados en `USUARIOS`, `EMPLEADOS` y `VENDEDOR`, y que `USUARIOS_PERFILES_SEGURIDAD` queda asociado al perfil de seguridad indicado en el Excel.
