## 1. SP de dataset

- [x] 1.1 Aplicar `db-scripts/sac/pendientes/proc-get-datos-notif-cierre-rec.sql`
  (`PROC_GET_DATOS_NOTIF_CIERRE_REC`, objeto nuevo), con confirmación explícita del desarrollador.
  Verificación: el script queda en `db-scripts/sac/aplicados/` y el SP figura en `RDB$PROCEDURES`.
- [x] 1.2 Validar el SP con un `SELECT` sobre DESARROLLO, con tres casos: un mensaje de reclamo con
  observaciones de varias líneas, uno con `<`/`&` (si existe) y un `COD_MENSAJE_CLIENTE` inexistente.
  Verificación: `RESPUESTA` sale escapada y con `<br>`, `EMAIL`/`CLIENTE`/`COD_RECLAMO`/`FECHA` vienen
  completos y el inexistente no devuelve filas.

## 2. Webservice de dataset

- [x] 2.1 Crear el webservice `PROC_GET_DATOS_NOTIF_CIERRE_REC` con `crear_webservice_desde_procedure`.
  No se declara como dependencia del SAC; si la tool lo linkea igual, dejarlo anotado. Verificación:
  `consultar_webservice_por_nombre('PROC_GET_DATOS_NOTIF_CIERRE_REC')` devuelve su
  `COD_METODO_WEBSERVICE`, y `consultar_parametros_webservice` muestra `P_COD_MENSAJE_CLIENTE`. Hecho: 111741967. La tool exige
  `formId` y lo linkeó al SAC (100384960).

## 3. Plantilla de notificación

- [x] 3.1 Aplicar `db-scripts/sac/pendientes/plantilla-notif-cierre-gestion-sac.sql` (después de 2.1),
  con confirmación explícita del desarrollador. Verificación: el `SELECT` final del script devuelve 1
  fila con `COD_METODO_WEBSERVICE` no nulo, `ACTIVO = 1` y el parámetro `P_COD_MENSAJE_CLIENTE`.
- [x] 3.2 Validar la integración con el servicio sin encolar envíos reales. Verificación:
  `SELECT * FROM PROC_GET_EVENTO_NOTIF_PEND('CIERREGESTIONSAC')` ejecuta sin error (0 filas).

## 4. SP de encolado

- [x] 4.1 Aplicar `db-scripts/sac/pendientes/proc-programar-notif-cierre-rec.sql`
  (`PROC_PROGRAMAR_NOTIF_CIERRE_REC`, objeto nuevo), con confirmación explícita del desarrollador.
  Verificación: el script queda en `db-scripts/sac/aplicados/` y el SP figura en `RDB$PROCEDURES`.
- [x] 4.2 Validar en DESARROLLO solo los casos que no encolan, que no insertan nada: un mensaje
  inexistente y un mensaje de reclamo cuyo estado no tiene `CERRADO = 1`. Verificación: ambos
  devuelven `RESULTADO = 0` con el motivo, y `EVENTOS_NOTIFICACIONES` no gana filas de
  `CIERREGESTIONSAC`.

## 5. Webservice de encolado

- [x] 5.1 Crear el webservice `PROC_PROGRAMAR_NOTIF_CIERRE_REC` con `crear_webservice_desde_procedure`
  y dejarlo linkeado al formulario `100384960` (con `linkear_webservice_formulario` si la tool no lo
  linkea). Verificación: `listar_webservices_del_formulario('100384960')` lo incluye y
  `consultar_parametros_webservice` muestra `P_COD_MENSAJE_CLIENTE`.

## 6. JS del botón Actualizar

- [x] 6.1 En `JK3-ADA/Forms/100384960-sac/eventos/100384960-10038120-CONTROL_FORM_10008120_CLICK.js`,
  dentro del callback OK de `GuardarTicketSac`, después de `var RESULTADO2 = ...` y antes del bloque
  `PRJ_SANTA_ROSA`, agregar
  `WebserviceJKMT.Ejecutar('PROC_PROGRAMAR_NOTIF_CIERRE_REC', { P_COD_MENSAJE_CLIENTE: RESULTADO2 }, ...)`
  con callbacks que solo hacen `console.log` (sin `alert`/`BSAlert`). Escribir el archivo completo,
  nunca append. Verificación: relectura en frío contra el original, con el resto del evento idéntico
  y la sintaxis validada con `node -e "new Function(src)"`.
- [x] 6.2 Llamar a `compilar_y_previsualizar` y esperar `exitoso: true`. Verificación: releer el `.js`
  y confirmar en `PROCESOS_SIS_CONTROL_EVENTOS` que la versión con mayor `COD_PROC_SIST_CTRL_EVENTO`
  del control 10038120 contiene `PROC_PROGRAMAR_NOTIF_CIERRE_REC` (si no aparece, el formulario no
  está tomado: pedirle al desarrollador que lo tome).

## 7. Testing automatizado (Playwright)

- [x] 7.1 `100384960-sac` ya está en `playwright/formularios.json`, así que el smoke genérico lo cubre y
  no hay spec que escribir. Correr `npm test -- -g "100384960-sac"` desde `playwright/` y verificar que
  pase. Solo prueba que el formulario abre; el resto de la validación es SQL (1.2, 3.2, 4.2) y manual.

## 8. Verificación manual

- [x] 8.1 (No aplica: la prueba se hizo en otra base, con la categoría y el estado configurados para cerrar la gestión.) Preparar un estado que cierre en DESARROLLO con
  `db-scripts/sac/datos-prueba/estado-prueba-cerrado.sql` (estado "PRUEBA", con confirmación del
  desarrollador). Verificación: `RESULTADOS_RECLAMOS.CERRADO = 1` para 1073741838.
- [x] 8.2 Confirmado por el desarrollador (2026-10-29), en otra base: el mail llegó con el texto y las observaciones de la actualización. El caso "estado que no cierra no encola" se validó por SQL en 4.2, no en la UI. Con un cliente de prueba que tenga email: actualizar una gestión con estado "PRUEBA" y
  observaciones de varias líneas. Comprobar que quedó un evento `CIERREGESTIONSAC` con
  `P_COD_MENSAJE_CLIENTE` igual al mensaje grabado, que el servicio lo marca con
  `FECHA_HORA_NOTIFICACION` y que el mail llega con los dos párrafos y la respuesta. Después,
  actualizar con un estado que no cierra y comprobar que no se encola nada. Confirmación del
  desarrollador con captura del mail.
- [x] 8.3 (No aplica: no se ejecutó el dato de prueba en DESARROLLO.) Revertir el dato de prueba con la limpieza indicada en el encabezado de
  `estado-prueba-cerrado.sql`. Verificación: `CERRADO` vuelve a `NULL`.
