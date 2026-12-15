## 1. Stored procedure de datos

- [x] 1.1 Escribir el script `db-scripts/ingreso_reclamo/pendientes/proc-get-datos-notif-reclamo.sql`
      con `CREATE OR ALTER PROCEDURE PROC_GET_DATOS_NOTIF_RECLAMO(P_COD_RECLAMO INTEGER)` (encabezado
      Nombre/Descripción/Última modificación; columnas `COD_RECLAMO`, `COD_CLIENTE`, `CLIENTE`,
      `EMAIL`, `CATEGORIA`, `CATEGORIA_PADRE`, `TIPO_SOLICITUD`, `FECHA`; primer mensaje por
      `FECHA_ORDEN`; fecha `dd/mm/aaaa` con `LPAD`/`EXTRACT`). No se ejecuta en este paso.
      Verificación: el archivo existe y su firma coincide con el requirement "Dataset de
      notificación del reclamo" de la spec.
- [x] 1.2 Con confirmación explícita del desarrollador, aplicar el script en DESARROLLO (o pedirle
      que lo corra) y moverlo a `db-scripts/ingreso_reclamo/aplicados/AAAAMMDD-proc-get-datos-notif-reclamo.sql`.
      Verificación: `extract_ddl` devuelve el procedure.
- [x] 1.3 Validar el SP con `query_database` contra reclamos reales de DESARROLLO: uno con muchos
      mensajes (p.ej. `1073744374`) devuelve 1 fila; uno inexistente devuelve 0 filas; `FECHA` sale
      con formato `dd/mm/aaaa`; `TIPO_SOLICITUD` nunca es vacío; el reclamo de la única categoría con
      padre (si tiene reclamos) devuelve `'Padre - Hoja'`.

## 2. Webservice

- [x] 2.1 Crear el webservice `PROC_GET_DATOS_NOTIF_RECLAMO` con la tool MCP
      `crear_webservice_desde_procedure`, después de verificar con `consultar_webservice_por_nombre`
      que no existe. Verificación: `consultar_webservice_por_nombre` devuelve
      `SELECT * FROM PROC_GET_DATOS_NOTIF_RECLAMO(@P_COD_RECLAMO)` y `consultar_parametros_webservice`
      lista `P_COD_RECLAMO` como entero.

## 3. Plantilla de notificación (configuración por base)

- [x] 3.1 Escribir el script `db-scripts/ingreso_reclamo/pendientes/plantilla-notif-alta-reclamo-autogestion.sql`
      con el `EXECUTE BLOCK` idempotente: busca el webservice por nombre (`EXIT` si no existe),
      `COD_PLANTILLA_NOTIFICACION` por `EVENTO = 'ALTARECLAMOAUTG'` o `GEN_ID(GEN_PLANTILLAS_NOTIFICACIONES, 1)`,
      `UPDATE OR INSERT` en `PLANTILLAS_NOTIFICACIONES` y en `PARAMS_PLANTILLAS_NOTIF`
      (`P_COD_RECLAMO`, `Entero`), más el `SELECT` de verificación al final. No se ejecuta en este
      paso. Verificación: los campos y marcadores del script coinciden con el requirement
      "Plantilla email ALTARECLAMOAUTG" y todos los marcadores existen como columnas del SP.
- [x] 3.2 Con confirmación explícita del desarrollador, ejecutar el script en DESARROLLO (o pedirle
      que lo corra) y moverlo a `db-scripts/ingreso_reclamo/aplicados/AAAAMMDD-plantilla-notif-alta-reclamo-autogestion.sql`.
      Verificación: el `SELECT` de verificación devuelve una fila con el `COD_METODO_WEBSERVICE`
      correcto, `ACTIVO = 1` y el parámetro `P_COD_RECLAMO`.
- [x] 3.3 (Descartada por el desarrollador, 2026-10-29.) Validar la idempotencia: re-ejecutar el script (con confirmación) y comprobar con
      `query_database` que sigue habiendo una sola fila con `EVENTO = 'ALTARECLAMOAUTG'` y un solo
      parámetro.
- [x] 3.4 Validar la integración con el servicio sin encolar envíos reales:
      `SELECT * FROM PROC_GET_EVENTO_NOTIF_PEND('ALTARECLAMOAUTG')` ejecuta sin error (0 filas,
      porque no hay eventos), lo que confirma que `CANT_INTERVALO` está cargado.

## 4. Testing

- [x] 4.1 (Descartada por el desarrollador, 2026-10-29: no hace falta.) Testing automatizado (Playwright): smoke genérico de `abm/ingreso_reclamo` (carga sin
      errores de consola) después de la tarea 8.3, si el formulario tiene smoke configurado. El
      resto de la validación es SQL (tareas 1.3, 3.3, 3.4 y 5.3).
- [x] 4.2 Confirmada por el desarrollador (2026-10-29): prueba de punta a punta OK. Verificación manual end-to-end (después de las tareas 5–8): con un cliente de prueba que
      tenga email, dar de alta una solicitud con el botón `CONTROL_FORM_100201508` y comprobar con `query_database` que
      quedó un evento en `EVENTOS_NOTIFICACIONES` (plantilla `ALTARECLAMOAUTG`) con su
      `PARAMS_EVENTOS_NOTIF` (`P_COD_RECLAMO` = el reclamo creado), que el servicio lo marca con
      `FECHA_HORA_NOTIFICACION` y que el mail llega con el texto de la plantilla. El desarrollador
      confirma la recepción con una captura.

## 5. Stored procedure de encolado

- [x] 5.1 Escribir el script `db-scripts/ingreso_reclamo/pendientes/proc-programar-notif-reclamo.sql`
      con `CREATE OR ALTER PROCEDURE PROC_PROGRAMAR_NOTIF_RECLAMO(P_COD_RECLAMO INTEGER,
      P_COD_CLIENTE INTEGER) RETURNS (RESULTADO SMALLINT, MENSAJE_ERROR VARCHAR(300))`: plantilla por
      `EVENTO = 'ALTARECLAMOAUTG'` y `ACTIVO = 1`, cliente del primer mensaje del reclamo igual a
      `P_COD_CLIENTE`, email no vacío, sin evento previo para el reclamo; si pasa todo, `INSERT` en
      `EVENTOS_NOTIFICACIONES` y `PARAMS_EVENTOS_NOTIF` (`ORDEN = 1`, `P_COD_RECLAMO`). Sin
      `WHEN ANY`. No se ejecuta en este paso. Verificación: firma y casos coinciden con el
      requirement "Encolado de la notificación de alta".
- [x] 5.2 Con confirmación explícita del desarrollador, aplicar el script en DESARROLLO (o pedirle
      que lo corra) y moverlo a `db-scripts/ingreso_reclamo/aplicados/AAAAMMDD-proc-programar-notif-reclamo.sql`.
      Verificación: `extract_ddl` devuelve el procedure.
- [x] 5.3 Validar los casos que no encolan contra DESARROLLO: reclamo inexistente, reclamo con otro
      `P_COD_CLIENTE` y cliente sin email (p.ej. reclamo `1073744374`) devuelven `RESULTADO = 0` con
      su `MENSAJE_ERROR` y no agregan filas a `EVENTOS_NOTIFICACIONES`. El caso exitoso y el de
      duplicado se cubren en la 4.2 (el segundo llamado sobre el mismo reclamo devuelve 0).

## 6. Webservice de encolado

- [x] 6.1 Crear el webservice `PROC_PROGRAMAR_NOTIF_RECLAMO` con `crear_webservice_desde_procedure`,
      después de verificar con `consultar_webservice_por_nombre` que no existe. Verificación:
      `consultar_webservice_por_nombre` devuelve `SELECT * FROM PROC_PROGRAMAR_NOTIF_RECLAMO(@P_COD_RECLAMO, @P_COD_CLIENTE)`
      y `consultar_parametros_webservice` lista ambos parámetros como enteros.
- [x] 6.2 Linkearlo al formulario `abm/ingreso_reclamo` (1002011566) con
      `linkear_webservice_formulario`. Verificación: aparece en `dependencias/dependencias.json`.

## 7. Salida `COD_RECLAMO` en `PROC_INSERT_RECLAMO_ARCHIVO`

- [x] 7.1 Extraer con `extract_ddl` el DDL actual de `PROC_INSERT_RECLAMO_ARCHIVO` a
      `db-scripts/ingreso_reclamo/rollback/proc-insert-reclamo-archivo-rollback.sql` y escribir
      `db-scripts/ingreso_reclamo/pendientes/proc-insert-reclamo-archivo-cod-reclamo.sql`: mismo
      cuerpo, `COD_RECLAMO INTEGER` agregado al final de `RETURNS` (reemplaza a la variable local
      del mismo nombre, que sigue entrando en NULL) y `P.COD_RECLAMO_RES` agregado al
      `SELECT ... INTO` de `PROC_INSERT_MENSAJE_RECLAMO`. No se ejecuta en este paso. Verificación:
      el diff contra el respaldo solo agrega esa salida y su asignación.
- [x] 7.2 Con confirmación explícita del desarrollador (script + respaldo), aplicarlo en DESARROLLO
      (o pedirle que lo corra) y moverlo a `aplicados/AAAAMMDD-proc-insert-reclamo-archivo-cod-reclamo.sql`;
      el respaldo pasa a `rollback/AAAAMMDD-proc-insert-reclamo-archivo-rollback.sql`.
      Verificación: `extract_ddl` devuelve la salida `COD_RECLAMO`.
- [x] 7.3 Verificar que `consultar_webservice_por_nombre('PROC_INSERT_RECLAMO_ARCHIVO')` sigue con
      `SELECT * FROM ...` (la salida nueva llega sin tocar el webservice). El caso real (alta que
      devuelve el reclamo creado) se cubre en la 4.2.

## 8. Formulario `abm/ingreso_reclamo`

- [x] 8.1 Volver `guardarFormulario()` de `eventos/1002011566-FORM_SCRIPTS.js` a su versión previa al
      change (quitar la llamada a `PROC_PROGRAMAR_NOTIF_RECLAMO` agregada en el OK de
      `FRAMEFORMGEN_guardarResultados`). Escribir el archivo completo y releerlo en frío.
      Verificación: el diff contra el original previo al change es vacío.
- [x] 8.2 En `eventos/1002011566-100201508-CONTROL_FORM_100201508_CLICK.js`, dentro del callback OK de
      `PROC_INSERT_RECLAMO_ARCHIVO` y antes del `BSAlert` de éxito, si `resultados[0].COD_RECLAMO`
      viene cargado, llamar a `WebserviceJKMT.Ejecutar('PROC_PROGRAMAR_NOTIF_RECLAMO', {
      P_COD_RECLAMO, P_COD_CLIENTE: _usuario.COD_CLIENTE }, ...)` de forma asincrónica; si falla,
      devuelve `RESULTADO = 0` o no hay `COD_RECLAMO`, solo `console.warn`. Requiere la 7.2. Escribir
      el archivo completo y releerlo en frío. Verificación: el diff contra el original solo agrega
      esa llamada.
- [x] 8.3 `compilar_y_previsualizar` y esperar `exitoso: true`.
