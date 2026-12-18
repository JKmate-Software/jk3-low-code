## 1. Diagnóstico de la subida en el cliente

- [x] 1.1 Con el desarrollador, en el SAC del servidor del cliente, subir un archivo chico (PDF o
  imagen) desde Actualizar Gestión con las herramientas del navegador abiertas y registrar la
  respuesta de `POST .../archivos/recibirarchivobase64`: código HTTP, `codError`, `resultado.URL` y
  `resultado.RUTA`. Hecho cuando la respuesta queda anotada en `design.md` (sección Context).
- [x] 1.2 Decidir según 1.1: si la Web API falla (error HTTP, `codError` distinto de `"0"`, carpeta
  sin permisos), pausar y reportar, porque no se corrige desde el JS. Si responde bien, confirmar con
  el desarrollador que `resultado.RUTA` es una ruta local que el servicio de notificaciones del
  cliente puede leer. Hecho con la decisión anotada en `design.md`.

## 2. Preparación

- [x] 2.1 Tomar el formulario `abm/sac` (100384960) con `jkmate-form-checkout` (ok del
  desarrollador). Hecho cuando `JK3-ADA/Forms/100384960-sac/` está montado y `AGENTS.md` leído.
- [x] 2.2 Tomar el webservice `PROC_GET_DATOS_NOTIF_CIERRE_REC` con `jkmate-dep-checkout` (ok del
  desarrollador). Hecho cuando figura en `listar_metodos_webservice_tomados_vcs`.
- [x] 2.3 Extraer el estado actual a `db-scripts/sac/rollback/`:
  `alterar-proc-get-datos-notif-cierre-rec-adjunto-rollback.sql` y `alterar-proc-programar-notif-cierre-rec-adjuntos-rollback.sql`
  (`extract_ddl` de `jk3-DESARROLLO`), y `plantilla-notif-cierre-adjunto-sac-rollback.sql` (`UPDATE`
  de `CAMPO_ADJUNTO` al valor actual y `DELETE` del parámetro `ORDEN = 2` de `CIERREGESTIONSAC`).
  Hecho con los tres archivos escritos y releídos.
- [x] 2.4 Extraer a `db-scripts/sac/rollback/` el estado previo para los scripts agregados el
  2026-12-18: `alterar-proc-insert-mensaje-reclamo-cod-mensaje-rollback.sql` (`extract_ddl`),
  `plantillas-notif-cierre-con-y-sin-adjunto-sac-rollback.sql` y
  `alterar-proc-programar-notif-cierre-rec-dos-plantillas-rollback.sql` (versión aplicada el 17/12).

## 3. Base de datos y webservice

- [x] 3.1 Revisar que la versión vigente en DESARROLLO de los dos SPs sea la de
  `aplicados/20261029-*` (comparar contra los rollback de 2.3). Si difiere, ajustar los scripts de
  `pendientes/` sobre la versión vigente antes de aplicar.
- [x] 3.2 Aplicar `db-scripts/sac/pendientes/alterar-proc-get-datos-notif-cierre-rec-adjunto.sql`
  (con confirmación, `jkmate-apply`). Verificar con
  `SELECT * FROM PROC_GET_DATOS_NOTIF_CIERRE_REC(<mensaje con adjunto>, <su COD_ARCHIVO>)` que
  devuelve `RUTA_ADJUNTO` y `NOMBRE_ARCHIVO`, y con `P_COD_ARCHIVO = 0` que vuelven nulos.
- [x] 3.3 Aplicar `db-scripts/sac/pendientes/alterar-proc-programar-notif-cierre-rec-adjuntos.sql`
  (mismo grupo de confirmación).
- [x] 3.4 Actualizar el webservice `PROC_GET_DATOS_NOTIF_CIERRE_REC`: `agregar_parametro_webservice`
  `P_COD_ARCHIVO` (`Integer`) y `modificar_webservice` con
  `SSQL = SELECT * FROM PROC_GET_DATOS_NOTIF_CIERRE_REC(@P_COD_MENSAJE_CLIENTE, @P_COD_ARCHIVO)`.
  Verificar con `consultar_parametros_webservice` y `consultar_webservice_por_nombre`.
- [x] 3.5 Aplicar `db-scripts/sac/pendientes/plantilla-notif-cierre-adjunto-sac.sql` (mismo grupo).
  Verificar con su `SELECT` final: 2 filas, `CAMPO_ADJUNTO = 'RUTA_ADJUNTO'`, parámetros 1 y 2.
- [x] 3.6 Aplicar `db-scripts/sac/pendientes/alterar-proc-insert-mensaje-reclamo-cod-mensaje.sql`.
  Verificar con `extract_ddl` que el `FOR` usa `V_COD_MENSAJE`.
- [x] 3.7 Aplicar `db-scripts/sac/pendientes/plantillas-notif-cierre-con-y-sin-adjunto-sac.sql` (antes
  de 3.8). Verificar con su `SELECT` final: 4 filas, `CIERREGESTIONSAC` con `CAMPO_ADJUNTO` nulo y
  `CIERREGESTIONSACADJ` con `'RUTA_ADJUNTO'`, mismo webservice y copia.
- [x] 3.8 Aplicar `db-scripts/sac/pendientes/alterar-proc-programar-notif-cierre-rec-dos-plantillas.sql`.

## 4. Formulario abm/sac

- [x] 4.1 Leer `docs/convenciones/preferencias-formularios.md` y buscar en `form.json` el control
  `spinner` (tipo 38). Si no existe, crearlo con `crear_control` (tipo 38, ID `spinner`) en el
  formulario.
- [x] 4.2 En `eventos/100384960-FORM_SCRIPTS.js`, reescribir `obtenerimagen` y `obtenerimagenAct`
  (comentando el código anterior con fecha y change): sin archivo elegido no hace nada; extensión en
  variable local; subida con `WebapiJKMT.llamada` (`destino: 'webservice'`, `controlador:
  'archivos'`, `metodo: 'recibirarchivobase64'`, `tipo: 'POST'`, `FOLDER: 'jkmtweb3'`, asíncrono);
  contador `subiendoAdjuntoSac` con `$("#spinner").show()/hide()`; `BSAlert` en `error` y cuando la
  respuesta no trae `URL`; al terminar bien, `guardarrutaIni`/`guardarrutaAct` y limpiar el selector.
  Hecho con `node --check` OK y diff contra el original solo en esas funciones.
- [x] 4.3 En `BTNGRABARINI_CLICK` y `CONTROL_FORM_10008120_CLICK`, al inicio: si
  `subiendoAdjuntoSac > 0`, `BSAlert("Esperá a que termine de subirse el archivo.")` y salir.
- [x] 4.4 En `CONTROL_FORM_10008120_CLICK`, después de `GuardarTicketSac`: grabar las filas de
  `GRIDADJACT` con `Insertar_Archivo_SAC_Recl` una tras otra (`BSAlert` con el archivo si falla o
  `RESULTADO` distinto de 1, en lugar de `alert`) y, cuando termina la última (o enseguida si no hay
  filas), llamar a `PROC_PROGRAMAR_NOTIF_CIERRE_REC` y `PROC_PROGRAMAR_NOTIF_INICIO_REC`; el
  `BSAlert` de éxito, la limpieza y `seleccionarCliente` quedan después. Comentar las llamadas
  anteriores con fecha y change. Hecho con relectura en frío del `.js` completo contra el original.
- [x] 4.5 `compilar_y_previsualizar` del 100384960 (`exitoso: true`) y relectura en frío de
  `form.json`/`form.html`: `spinner` presente (si se creó) y los controles `inputFileToLoadAct`,
  `GRIDADJACT` y `btnActualizarAct` sin cambios.

## 5. Verificación en DESARROLLO

- [x] 5.1 En el SAC de DESARROLLO, cerrar una gestión de prueba (cliente con email de prueba) desde
  Actualizar con dos archivos, en una gestión que ya tenga otras actualizaciones: verificar que
  `GuardarTicketSac` devolvió el mensaje recién grabado, dos filas en `ARCHIVOS_ADJUNTOS_SAC` con
  `RUTA_REAL` colgadas de ese mensaje y dos eventos de `CIERREGESTIONSACADJ` con `P_COD_ARCHIVO`
  distintos (consulta a `EVENTOS_NOTIFICACIONES` y `PARAMS_EVENTOS_NOTIF`). Con eso se cierra también
  la verificación con adjunto de 3.2.
- [x] 5.2 Cerrar otra gestión sin adjuntos y verificar un solo evento de `CIERREGESTIONSAC` con
  `P_COD_ARCHIVO = 0`. Si el servicio de notificaciones corre en DESARROLLO, confirmar que ese email
  sale sin adjunto y que los de 5.1 salen con su archivo.
- [x] 5.3 Forzar un error de subida (por ejemplo, Web API detenida o extensión rechazada) y verificar
  el `BSAlert` y que el archivo no entra en la grilla; verificar el aviso al grabar con una subida en
  curso.

## 6. Envío

- [x] 6.1 Smoke y envío: correr el testing automatizado (sección 7) y, con ok del desarrollador,
  `enviar_formulario_vcs` de 100384960 (sube también el webservice tomado y libera). Verificar con
  `buscar_formulario_vcs` que queda liberado.

## 7. Testing automatizado (Playwright)

- [x] 7.1 `abm/sac` (100384960) ya está en `playwright/formularios.json`: lo cubre el smoke genérico,
  sin spec nuevo. Comando: `cd playwright && npm test -- specs/_smoke.spec.js -g "100384960"
  --project=DESARROLLO` (el `npm test -- -g "100384960"` completo falla hoy al cargar specs ajenos).
  Hecho con el test en verde.

## 8. Testing con Claude in Chrome

- [x] 8.1 Si la extensión está disponible: en el SAC de DESARROLLO, subir un archivo en Actualizar
  Gestión, ver la pantalla de cargando, la fila en `GRIDADJACT`, y el `BSAlert` al intentar grabar
  durante la subida. Si no está disponible, lo cubre 5.3 con confirmación del desarrollador.

## 9. Verificación manual en el cliente

- [x] 9.1 Con el formulario, el webservice y los scripts desplegados en Campos de Paz en el orden de
  `design.md` (Migration Plan; el SP de datos con su versión con `EMAILCOPIA`): el desarrollador
  cierra una gestión de prueba con un archivo y otra sin archivo, y confirma (con captura) que el
  cliente de prueba recibe los dos emails de cierre, el primero con el archivo adjunto, con el asunto,
  el cuerpo y la copia a control interno de siempre.
