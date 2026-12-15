## 1. SP y webservice de dataset

- [x] 1.1 Aplicar `db-scripts/sac/pendientes/proc-get-datos-notif-inicio-rec.sql`
  (`PROC_GET_DATOS_NOTIF_INICIO_REC`, objeto nuevo), con confirmación explícita del desarrollador.
  Verificación: el script queda en `db-scripts/sac/aplicados/` y el SP figura en `RDB$PROCEDURES`.
- [x] 1.2 Validar el SP con un `SELECT` sobre DESARROLLO, con tres casos: un mensaje de reclamo con
  subcategoría, uno solo con categoría y un `COD_MENSAJE_CLIENTE` inexistente. Verificación:
  `TIPO_SOLICITUD` sale `Categoría - Subcategoría` y `Categoría` respectivamente, `EMAIL`/`CLIENTE`/
  `COD_RECLAMO`/`FECHA` vienen completos y el inexistente no devuelve filas.
- [x] 1.3 Crear el webservice `PROC_GET_DATOS_NOTIF_INICIO_REC` con `crear_webservice_desde_procedure`.
  No se declara como dependencia del SAC; si la tool lo linkea igual (exige `formId`), dejarlo anotado.
  Verificación: `consultar_webservice_por_nombre('PROC_GET_DATOS_NOTIF_INICIO_REC')` devuelve su
  `COD_METODO_WEBSERVICE` y `consultar_parametros_webservice` muestra `P_COD_MENSAJE_CLIENTE`. Hecho: 111741994,
  con `P_COD_MENSAJE_CLIENTE` (Integer). La tool exige `formId` y lo linkeó al SAC (100384960).

## 2. Plantilla de notificación

- [x] 2.1 Aplicar `db-scripts/sac/pendientes/plantilla-notif-inicio-gestion-sac.sql` (después de 1.3),
  con confirmación explícita del desarrollador. Verificación: el `SELECT` final del script devuelve 1
  fila de `INICIOGESTIONSAC` con `COD_METODO_WEBSERVICE` no nulo, `ACTIVO = 1`, el parámetro
  `P_COD_MENSAJE_CLIENTE` y el `ASUNTO` con "N°" bien escrito; su `ASUNTO` y `PLANTILLA` coinciden con
  los de `ALTARECLAMOAUTG`; y `SELECT * FROM PROC_GET_EVENTO_NOTIF_PEND('INICIOGESTIONSAC')` ejecuta
  sin error.

## 3. SP de encolado

- [x] 3.1 Aplicar `db-scripts/sac/pendientes/proc-programar-notif-inicio-rec.sql`
  (`PROC_PROGRAMAR_NOTIF_INICIO_REC`, objeto nuevo), con confirmación explícita del desarrollador.
  Verificación: el script queda en `db-scripts/sac/aplicados/` y el SP figura en `RDB$PROCEDURES`.
- [x] 3.2 Validar en DESARROLLO solo los casos que no encolan, que no insertan nada: un mensaje
  inexistente y un mensaje de reclamo con resultado `CERRADO = 1` (si no hay ninguno grabado,
  alcanza con el inexistente). Verificación: devuelven `RESULTADO = 0` con el motivo y
  `EVENTOS_NOTIFICACIONES` no gana filas de `INICIOGESTIONSAC`.

## 4. Webservice de encolado

- [x] 4.1 Crear el webservice `PROC_PROGRAMAR_NOTIF_INICIO_REC` con `crear_webservice_desde_procedure`
  y dejarlo linkeado al formulario `100384960` (con `linkear_webservice_formulario` si no quedó).
  Verificación: `listar_webservices_del_formulario('100384960')` lo incluye y
  `consultar_parametros_webservice` muestra `P_COD_MENSAJE_CLIENTE`.

## 5. JS de Nuevo ingreso y Actualizar Gestión

Requiere el formulario `100384960-sac` tomado y montado en `JK3-ADA/Forms/`.

- [x] 5.1 En `JK3-ADA/Forms/100384960-sac/eventos/100384960-1003881-BTNGRABARINI_CLICK.js`, dentro del
  callback OK de `GuardarTicketSac`, después de `var RESULTADO2 = resultados[0].COD_MENSAJE_CLIENTE;`
  y antes del bloque `PRJ_SANTA_ROSA`, agregar
  `WebserviceJKMT.Ejecutar('PROC_PROGRAMAR_NOTIF_INICIO_REC', { P_COD_MENSAJE_CLIENTE: RESULTADO2 }, ...)`
  con callbacks que solo hacen `console.log`. Escribir el archivo completo, nunca append.
  Verificación: relectura en frío contra el original, con el resto del evento idéntico y la sintaxis
  validada con `node -e "new Function(src)"`.
- [x] 5.2 En `JK3-ADA/Forms/100384960-sac/eventos/100384960-10038120-CONTROL_FORM_10008120_CLICK.js`,
  agregar la misma llamada a continuación de la llamada existente a `PROC_PROGRAMAR_NOTIF_CIERRE_REC`
  (que no se modifica). Misma verificación que 5.1.
- [x] 5.3 Llamar a `compilar_y_previsualizar` y esperar `exitoso: true`. Verificación: releer los dos
  `.js` y confirmar en `PROCESOS_SIS_CONTROL_EVENTOS` que la versión con mayor
  `COD_PROC_SIST_CTRL_EVENTO` de los controles 1003881 y 10038120 contiene
  `PROC_PROGRAMAR_NOTIF_INICIO_REC`; que `CONTROL_FORM_10039735_CLICK` no lo contiene; y agregar
  `PROC_PROGRAMAR_NOTIF_INICIO_REC` en `dependencias/dependencias.json` si la tool no lo hizo.

## 6. Testing automatizado (Playwright)

- [x] 6.1 `100384960-sac` ya está en `playwright/formularios.json`, así que el smoke genérico lo cubre
  y no hay spec que escribir. Correr `npm test -- -g "100384960-sac"` desde `playwright/` y verificar
  que pase. Solo prueba que el formulario abre; el resto se valida por SQL (1.2, 2.1, 3.2) y a mano.

## 7. Verificación manual

- [x] 7.1 Con un cliente de prueba que tenga email: grabar una gestión desde Nuevo ingreso con
  categoría y subcategoría y un resultado de estado iniciado que no cierre, y después actualizarla
  desde Actualizar Gestión. Comprobar que cada mensaje dejó un evento `INICIOGESTIONSAC` con su
  `P_COD_MENSAJE_CLIENTE`, que el servicio lo marca con `FECHA_HORA_NOTIFICACION` y que llegan los
  emails con el asunto `Recibimos tu solicitud N° <reclamo> - <Categoría> - <Subcategoría>` y el texto
  de inicio de solicitud. Confirmación del desarrollador con captura del mail.
- [x] 7.2 Actualizar con un resultado `CERRADO = 1` y finalizar otra gestión desde el modal Finalizar
  trámite. Comprobar que ninguno encola `INICIOGESTIONSAC` y que el de cierre sigue encolando
  `CIERREGESTIONSAC`. Confirmación del desarrollador.

Hecho: el desarrollador confirmó 7.1 y 7.2 el 2026-11-18, probadas en el entorno de Medellín.
