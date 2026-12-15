## 1. Scripts de base de datos (pendientes de confirmación)

- [x] 1.1 Escribir el script `ALTER PROCEDURE PROC_GET_RESUMEN_DASH_X_DES` (parámetro
  `P_COD_USUARIO` -> `P_COD_DESARROLLADOR`, resolución interna vía `IN (SELECT COD_USUARIO FROM
  USUARIOS WHERE COD_DESARROLLADOR = :P_COD_DESARROLLADOR)` donde corresponda, validación contra
  `DESARROLLADORES`, ver design.md - Decisions 1/2) en
  `db-scripts/dashboard_detallex_desarrollador/pendientes/alter-proc-get-resumen-dash-x-des.sql` y
  verificar que el archivo quedó creado con el DDL completo
- [x] 1.2 Escribir el script equivalente para `PROC_GET_TIPOS_TAREA_DASH_X_DES` en
  `db-scripts/dashboard_detallex_desarrollador/pendientes/alter-proc-get-tipos-tarea-dash-x-des.sql`
  y verificar que el archivo quedó creado
- [x] 1.3 Escribir el script equivalente para `PROC_GET_TICK_RESP_DASH_X_DES` en
  `db-scripts/dashboard_detallex_desarrollador/pendientes/alter-proc-get-tick-resp-dash-x-des.sql`
  y verificar que el archivo quedó creado
- [x] 1.4 Escribir el script equivalente para `PROC_GET_BACKLOG_DASH_X_DES` en
  `db-scripts/dashboard_detallex_desarrollador/pendientes/alter-proc-get-backlog-dash-x-des.sql`
  y verificar que el archivo quedó creado
- [x] 1.5 Escribir el script equivalente para `PROC_GET_CUMPLIM_DASH_X_DES` en
  `db-scripts/dashboard_detallex_desarrollador/pendientes/alter-proc-get-cumplim-dash-x-des.sql`
  y verificar que el archivo quedó creado
- [x] 1.6 Esperar confirmación explícita del desarrollador para cada script antes de ejecutarlo;
  tras confirmación, ejecutarlo (si la tool lo permite) o pedirle al desarrollador que lo corra, y
  recién entonces mover el archivo a `aplicados/` con prefijo `AAAAMMDD-` — verificar que los 5
  procedures quedan con la nueva firma (`extract_ddl` sobre cada uno)

- [x] 1.7 (Ampliación de alcance, ver design.md) Escribir el script equivalente para
  `PROC_LIST_HORAS_AGENDA_SEM` (parámetro `P_COD_USUARIO` -> `P_COD_DESARROLLADOR`, mismo patrón de
  resolución `IN (SELECT COD_USUARIO FROM USUARIOS WHERE COD_DESARROLLADOR = ...)` sobre
  `EVENTOS.COD_USUARIO_CREADOR`, validación contra `DESARROLLADORES`) en
  `db-scripts/dashboard_detallex_desarrollador/pendientes/alter-proc-list-horas-agenda-sem.sql`,
  esperar confirmación explícita del desarrollador, ejecutarlo y mover a `aplicados/` con prefijo
  `AAAAMMDD-` — verificar con `extract_ddl` que quedó con la nueva firma

## 2. Webservices

- [x] 2.1 Para cada uno de los 5 webservices (`PROC_GET_RESUMEN_DASH_X_DES`,
  `PROC_GET_TIPOS_TAREA_DASH_X_DES`, `PROC_GET_TICK_RESP_DASH_X_DES`,
  `PROC_GET_BACKLOG_DASH_X_DES`, `PROC_GET_CUMPLIM_DASH_X_DES`), confirmar con
  `consultar_parametros_webservice` que el nombre de parámetro registrado coincide con
  `P_COD_DESARROLLADOR` tras aplicar el script de 1.6 (gotcha de `jk3-javascript-conventions`: el
  nombre registrado puede no coincidir con el de la firma del SP) — verificar listando los
  parámetros de cada uno. Resultado: los 5 siguen registrados como `P_COD_USUARIO` (tanto el
  parámetro como el `SSQL`, ej. `SELECT * FROM PROC_GET_RESUMEN_DASH_X_DES(@P_COD_USUARIO)`) — ninguno
  coincide todavía con la firma ya renombrada del SP, confirma que hace falta la tarea 2.2 en los 5
- [x] 2.2 Renombrar con `modificar_parametro_webservice` (o `modificar_webservice`, según
  corresponda) el parámetro de cada uno de los 5 webservices de `P_COD_USUARIO` a
  `P_COD_DESARROLLADOR` — verificar releyendo `consultar_parametros_webservice` de cada uno.
  Se actualizó también el `SSQL` de cada webservice (`modificar_webservice`), ya que el texto crudo
  referenciaba `@P_COD_USUARIO` y no se actualiza solo con el renombre del parámetro registrado

- [x] 2.3 (Ampliación de alcance) Para el webservice `PROC_LIST_HORAS_AGENDA_SEM`: confirmar con
  `consultar_parametros_webservice` el nombre registrado, renombrar a `P_COD_DESARROLLADOR` con
  `modificar_webservice` (SSQL) + `modificar_parametro_webservice`, y verificar releyendo ambos

## 3. Control del formulario

- [x] 3.1 Usar `modificar_control` sobre `COMBO_DESARROLLADOR` (170772709, formulario 170771187)
  para cambiar `CAMPO_CLAVE_DATASET` de `COD_USUARIO` a `COD_DESARROLLADOR` (sin tocar el
  `DATASET` ni `CAMPO_DESC_DATASET`) — verificar con `obtener_estado_formulario` buscando el ID
  170772709 que `CAMPO_CLAVE_DATASET` quedó en `COD_DESARROLLADOR`. **Hallazgo corregido durante el
  apply:** el supuesto de design.md ("el combo ya trae `DATASET` con `COD_DESARROLLADOR` como
  tercera columna, agregado por otro change en curso") resultó falso -- el control no tenía
  `DATASET` ni `CAMPO_DESC_DATASET` configurados en absoluto (confirmado con
  `obtener_estado_formulario`/`form.json`: el combo no traía ningún dato). Se seteó `DATASET:
  SELECT * FROM PROC_GET_DESARROLLADORES` (mismo origen que el combo "Desarrollador" de
  `abm/misTareas`, control 17042370) y `CAMPO_DESC_DATASET: ALIAS` (esa columna ya la devuelve el
  procedure vía `JOIN USUARIOS`) — verificado releyendo `form.json` tras `compilar_y_previsualizar`

## 4. Eventos JS

- [x] 4.1 Editar `eventos/170771187-FORM_onLoad.js`: cambiar el parámetro enviado a
  `WebserviceJKMT.Ejecutar()` sobre `PROC_GET_RESUMEN_DASH_X_DES` de `cod_usuario` a
  `cod_desarrollador`, tomando el valor directamente del `value` de `COMBO_DESARROLLADOR` (ya
  `COD_DESARROLLADOR` tras la tarea 3.1) — verificar leyendo el archivo tras guardar que ya no
  queda ninguna referencia a `cod_usuario` para estos webservices. Se usó el global `_cod_desarrollador`
  (mismo mecanismo que ya usa `abm/misTareas`) en vez de `_usuario.COD_USUARIO` para la
  preselección y las 6 llamadas iniciales (incluida `iniciarGraficoHorasPorSemana`, ver 4.2/ampliación
  de alcance)
- [x] 4.2 Editar `eventos/170771187-FORM_SCRIPTS.js`: cambiar el parámetro enviado a
  `WebserviceJKMT.Ejecutar()` en las 5 llamadas (`PROC_GET_RESUMEN_DASH_X_DES`,
  `PROC_GET_TIPOS_TAREA_DASH_X_DES`, `PROC_GET_TICK_RESP_DASH_X_DES`,
  `PROC_GET_BACKLOG_DASH_X_DES`, `PROC_GET_CUMPLIM_DASH_X_DES`) de `cod_usuario`/`P_COD_USUARIO` a
  `cod_desarrollador`/`P_COD_DESARROLLADOR`, recibiendo el nuevo valor como parámetro de la función
  que arma cada llamada — verificar leyendo el archivo tras guardar que las 5 llamadas usan el
  nuevo nombre. Ampliación de alcance (ver design.md): se migró también la 6ª función,
  `iniciarGraficoHorasPorSemana` (`PROC_LIST_HORAS_AGENDA_SEM`), porque `COMBO_DESARROLLADOR_ONSELECTITEM`
  le pasa el mismo `value` que al resto y ese procedure dejaba de recibir un `COD_USUARIO` válido tras
  la tarea 3.1 — confirmado con el desarrollador
- [x] 4.3 Editar `eventos/170771187-170772709-COMBO_DESARROLLADOR_ONSELECTITEM.js`: el `value`
  recibido por el handler ya es `COD_DESARROLLADOR` tras la tarea 3.1 — actualizar el nombre de la
  variable/parámetro interno que lo referencia de `codUsuario`/similar a `codDesarrollador` donde
  corresponda, y confirmar que se lo propaga igual a las funciones de `FORM_SCRIPTS` que repintan
  los 6 paneles — verificar leyendo el archivo tras guardar. El archivo ya pasaba `value` (el nombre
  del parámetro del propio evento, sin variable intermedia) a las 6 funciones sin cambios; no hizo
  falta tocarlo — las 6 funciones de destino ya tratan ese valor como `COD_DESARROLLADOR` tras 4.1/4.2

## 5. Compilación y verificación

- [x] 5.1 Ejecutar `compilar_y_previsualizar` tras completar las tareas 3 y 4, esperar
  `exitoso: true`
- [x] 5.2 Releer `form.json`/`form.html` en frío (buscar los IDs 170772709 y los 3 eventos
  puntuales, no listar el árbol completo) y confirmar que `CAMPO_CLAVE_DATASET` y las llamadas a
  los 5 webservices quedaron consistentes con lo editado. Confirmado: `form.json` tiene
  `CAMPO_CLAVE_DATASET: "COD_DESARROLLADOR"` en 170772709, y `form.html` renderiza el `<select
  id="COMBO_DESARROLLADOR">` sin cambios de estructura esperables

## 6. Testing

- [x] 6.1 Testing automatizado (Playwright): actualizar
  `playwright/specs/dashboardDetallexDesarrollador.spec.js` (crearlo si no existe) cubriendo: carga
  inicial del dashboard para el desarrollador logueado (los 6 paneles muestran datos, no `"-"` ni
  error), y cambio de selección en `COMBO_DESARROLLADOR` (como admin) recalculando los 6 paneles
  con los datos del desarrollador recién seleccionado. Spec actualizado (ya existía, cubría el
  dominio `COD_USUARIO`): renombrado `COD_OTRO_USUARIO` -> `COD_OTRO_DESARROLLADOR`, parámetros
  `codUsuario` -> `codDesarrollador` en los 5 helpers `esperarLlamada*`, comentarios/título del test
  de "Horas por semana" actualizados al dominio `COD_DESARROLLADOR`.
  **Hallazgo durante la corrida:** el valor esperado hardcodeado de la preselección del combo
  (`100134`/`DEV-ZALOVCS`) estaba obsoleto -- el admin de prueba real configurado en
  `playwright/local/CREAR.json` (`credenciales.adminDashboardDetalleDesarrollador`) es `BAUTISTAR`
  (`COD_DESARROLLADOR=170421`, confirmado con `query_database`), no `DEV-ZALOVCS`. Corregido a
  `170421`/`BAUTISTAR`. Además se confirmó que `_cod_desarrollador` (global de sesión) sí resuelve
  correctamente al desarrollador del usuario logueado -- la sospecha inicial de que reflejaba "el
  desarrollador dueño del ambiente" en vez del usuario logueado fue descartada: ambos coinciden
  porque el admin de prueba de este formulario es justamente BAUTISTAR.
  Corrida acotada (`-g`, nunca la suite completa) de los tests de combo/selección de este change:
  8/9 pasaron. El único que falló (`admin: seleccionar un desarrollador distinto... actualiza el
  href del link al tablero`) **no pertenece a este change** -- es de `ba-redirigir-link-tablero-
  tareas-backlog` (tarea pausada por el desarrollador durante este apply) y falla por el mismo
  `DEV-ZALOVCS` hardcodeado obsoleto; queda fuera de este change, a corregir por esa otra tarea
- [x] 6.2 Verificación manual: comparar, para 2-3 desarrolladores (incluyendo alguno de los 7 con
  más de un `COD_USUARIO` -- ver design.md hallazgo clave: `100005`, `100132`, `100136`, `100846`,
  `100936`, `100944`, `1008410`), los valores de los 6 paneles antes y después del cambio, y
  confirmar con el desarrollador que coinciden (captura o descripción explícita de lo visto).
  Confirmado explícitamente por el desarrollador: funciona
