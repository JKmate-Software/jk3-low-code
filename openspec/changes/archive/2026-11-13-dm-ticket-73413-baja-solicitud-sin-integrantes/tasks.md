## 1. Rollback previo (objetos existentes que se modifican)

- [x] 1.1 Extraer con `extract_ddl` de `jk3-DESARROLLO` (envuelto en `SET TERM`) el DDL vigente de
      `PROC_ALTA_BASICA_EXTINTO`, `PROC_GRABAR_ORDEN_SERVICIO`, `PROC_INGRESO_ARTS_SERVICIO_SEP`,
      `PROC_CREAR_ACCIONES_X_SERV_SEP` y `PROC_LLAMADA_A_SERVICIO_SEP` a `db-scripts/consulta_llamadas_cc/rollback/`
      (`02-…`, `03-…`, `04-…`, `05-…`, `07-…-rollback.sql`). Verificación: los 5 archivos existen y conservan la firma
      actual (9, 24, 15, 2 y 9 entradas respectivamente; `PROC_CREAR_ACCIONES_X_SERV_SEP` con salida `OUTPUT_PARAM`).

## 2. Base de datos (DESARROLLO, `db-scripts/consulta_llamadas_cc/pendientes/`, en este orden)

- [x] 2.1 Columnas `COD_CONFIGURACION`, `COD_CLIENTE_SS`, `ORDEN_SS` en `SERVICIO_SEPELIO_ARTICULOS`:
      `01-servicio-sepelio-articulos-columnas-ss.sql`. Verificación: `RDB$RELATION_FIELDS` las muestra con dominio
      `T_CLAVE_UNICA`.
- [x] 2.2 Nivelar `PROC_ALTA_BASICA_EXTINTO` (+`NOMBRE_DOS_EXTINTO DEFAULT NULL`): `02-proc-alta-basica-extinto.sql`.
      Verificación: 10 parámetros de entrada en `RDB$PROCEDURE_PARAMETERS`.
- [x] 2.3 Nivelar `PROC_GRABAR_ORDEN_SERVICIO` (cuerpo Plenitud, +`TIPO_DOCUMENTO_CLIENTE DEFAULT NULL`):
      `03-proc-grabar-orden-servicio.sql`. Verificación: 25 parámetros de entrada.
- [x] 2.4 Nivelar `PROC_INGRESO_ARTS_SERVICIO_SEP` (cuerpo Plenitud, 6 parámetros nuevos `DEFAULT NULL`):
      `04-proc-ingreso-arts-servicio-sep.sql`. Verificación: 21 parámetros de entrada y
      `SELECT * FROM PROC_INGRESO_ARTS_SERVICIO_SEP(...)` con 15 argumentos sigue siendo válido (lo prepara sin error
      `get-execution-plan` o una llamada de prueba con un servicio de prueba, a criterio del desarrollador).
- [x] 2.5 Nivelar `PROC_CREAR_ACCIONES_X_SERV_SEP` (cuerpo Plenitud, salidas `RESULTADO` + `OUTPUT_PARAM`):
      `05-proc-crear-acciones-x-serv-sep.sql`. Verificación: 2 entradas y 2 salidas (`RESULTADO`, `OUTPUT_PARAM`) en
      `RDB$PROCEDURE_PARAMETERS`.
- [x] 2.6 Alta de la macro `SOLEDOBAJA` sin valor: `06-macro-soledobaja.sql`. Verificación:
      `SELECT * FROM CONFIGURACION_GENERAL WHERE MACRO = 'SOLEDOBAJA'` devuelve 1 fila con `TABLA_REFERENCIA =
      'ESTADOS_DEUDAS'` y valores nulos.
- [x] 2.7 `PROC_LLAMADA_A_SERVICIO_SEP` (base Plenitud + pre-validación -17 + baja de cabecera):
      `07-proc-llamada-a-servicio-sep.sql`. Verificación: compila, `extract_ddl` en frío coincide con el script y la
      firma sigue siendo de 9 entradas / 5 salidas.
- [x] 2.8 Relevar con `JKMT_DONDE_SE_USA` que no aparecieron consumidores nuevos de los 5 SPs desde el propose (ver
      Impact del proposal). Verificación: misma lista que en `proposal.md`, o `proposal.md` actualizado.
- [x] 2.9 (Se aplica antes de 2.7.) Columna `ORDEN_ASOCIADO` (`INTEGER`, nullable) en `CALL_CENTER_LLAMADAS_ARTICULOS`,
      que lee el SP de Plenitud y faltaba en DESARROLLO (detectado al compilar 2.7):
      `01b-call-center-llamadas-articulos-orden-asociado.sql`. Verificación: `RDB$RELATION_FIELDS` la muestra y 2.7 compila.

## 3. Formulario `abm/consulta_llamadas_cc` (100384984)

- [x] 3.1 Tomar el formulario (`tomar_formulario_inspeccion`) y leer su `AGENTS.md`. Verificación: la carpeta
      `JK3-ADA/Forms/100384984-consulta_llamadas_cc/` está montada con `eventos/`. (Tomado por el desarrollador el
      2026-11-12; eventos vigentes idénticos a `plenitud-test`, base acordada para 3.2 y 3.3.)
- [x] 3.2 Modificar el evento existente click del control 100382891 ("Actualizar y convertir", `CONTROL_FORM_100382891_CLICK`):
      tomar `let codLlamada = $("#lblCodLLamada").val();` (lo guarda `convertirLlamada()`, ver 3.3), enviarlo como
      `COD_LLAMADA` a `Set_Cliente_Nuevo_SS_Llamada`,
      llamar `logicaConvertir(codLlamada)` y reemplazar `alert(error)` por `BSAlert(error)`. Escribir el código completo
      en el `.js` del evento (o `crear_evento_control` con el código entero) y releerlo en frío contra el original.
      Verificación: el `.js` releído contiene las 3 modificaciones y el resto del código sin cambios.
- [x] 3.3 En `FORM_SCRIPTS` (evento de formulario, versión vigente 172791, igual a `plenitud-test`): agregar
      `mostrarResultadoConversion(resultados)` que, si `resultados.length === 0` o `resultados[0].COD_ERROR` está
      informado, muestra `BSAlert(resultados[0].MSG_ERROR_OS || "No se pudo convertir la llamada (código " + COD_ERROR +
      ")")` y no sigue; si no, mantiene lo que hacen hoy los callbacks: `BSAlert("Se genero el servicio sepelio
      exitosamente con nro: " + CODIGO_SER_SEP)` + `buscarLlamadas()`. Usarla en los 7 callbacks de éxito de
      `Insertar_Llamada_a_Ser_Sep` (`insertarLlamadaModal` y los 6 de `logicaConvertir`) y cambiar los `alert(error)` de
      esos 7 callbacks por `BSAlert(error)`. En `convertirLlamada()`, antes de `$("#MODTIT").show()`, guardar
      `$("#lblCodLLamada").val(data[seleccionado].COD_LLAMADA)`. Escribir el evento completo y releerlo en frío (1.049
      líneas: comparar cantidad de líneas y diff contra el original). Verificación: diff limitado a la función nueva, a
      los 7 callbacks y a esa línea de `convertirLlamada()`.
- [x] 3.4 `compilar_y_previsualizar` (aunque solo se editaron eventos existentes) y esperar `exitoso: true`; verificar en
      frío `form.json`/`form.html` buscando el control 100382891. Verificación: compilación exitosa y control presente.

## 4. Pruebas en DESARROLLO

- [x] 4.1 Macro sin valor + llamada cuyo afiliado es el único integrante activo de una configuración: convertir desde
      `abm/consulta_llamadas_cc`. Verificación: alerta con el texto de `SOLEDOBAJA` (-17); sin `EXTINTOS`/`SERVICIO_SEPELIO`
      nuevos (comparar `GEN_ID(GEN_SERVICIO_SEPELIO, 0)` antes y después) y la llamada sin 'Conv.a Servicio'.
      (Validado en plenitud-test el 2026-11-12: llamada 5255, solicitud 594996. Alerta -17; `GEN_SERVICIO_SEPELIO` sin
      cambios en 64200, sin extinto del documento, integrante activo y cabecera en 2007.)
- [x] 4.2 Configurar `SOLEDOBAJA` con un estado `ACTIVA = 0` y repetir 4.1. Verificación: servicio generado;
      `CONFIG_CUOTAS_PERIODICAS` con ese `COD_ESTADO_DEUDA`, `FECHA_BAJA` = `FECHA_DECESO` y `COD_USUARIO_BAJA` del usuario.
      (Validado en plenitud-test el 2026-11-12 con `SOLEDOBAJA = 5000`: llamada 5254 → servicio 64200, solicitud 595520; y
      llamada 5255 → servicio 64201, solicitud 594996. Ambas cabeceras en 5000, `FECHA_BAJA` 2026-11-12, usuario 246.)
- [x] 4.3 Llamada cuyo afiliado comparte la configuración con otro integrante activo (con la macro sin valor).
      Verificación: conversión exitosa y cabecera sin cambios.
      (Validado en plenitud-test el 2026-11-12 con la macro en 5000: llamada 5256 → servicio 64202; en la solicitud 595572
      sale solo la integrante fallecida y la cabecera sigue en 2007, sin baja y con la misma titular. Cuando quedan
      integrantes el SP no lee la macro, así que el resultado no depende de su valor.)
- [x] 4.4 Llamada con titular fallecido y titular nuevo desde el modal `MODTIT` ("Actualizar y convertir").
      Verificación: `CALL_CENTER_LLAMADAS.COD_CLIENTE_NUEVO_SS` grabado, servicio generado y
      `CONFIG_CUOTAS_PERIODICAS.COD_CLIENTE` = titular nuevo.
      (Validado en plenitud-test el 2026-11-13 en lo que corresponde al change: llamada 5258, solicitud 595599, modal
      abierto desde consola; `COD_CLIENTE_NUEVO_SS` = 7359656 grabado por el botón y servicio 64204 generado. El cambio de
      titular de la cabecera no se ejecutó porque la llamada tenía `ES_TITULAR_SS` nulo: ese dato no lo graba el alta del
      preservicio ni lo devuelve `Get_Llamadas_Estado`, falla previa fuera del change, anotada en la tarea #6720.)
- [x] 4.5 Llamada sin solicitud de servicio social. Verificación: conversión igual que antes; el `CODIGO` del servicio
      sigue la numeración esperada (comparar con el último `SERVICIO_SEPELIO.CODIGO` de la sucursal).
      **Fuera del change (decisión del desarrollador, 2026-11-13).** En Plenitud el SP fuera de los bloques `73413` es el
      mismo código vigente y ya corrió en 5 conversiones (5254-5258) con numeración correlativa (013371-013375). Queda sin
      probar en DESARROLLO, donde el SP se niveló completo y cambió la numeración: si la migración se sube para otros
      clientes además de Plenitud, convertir antes la llamada 7 de DESARROLLO (servicio esperado código 1410303).
      **Validado en DESARROLLO el 2026-11-13:** llamada 7 (sin solicitud, sucursal 14, tipo 4) → servicio 12564, código
      1410303 (sigue a 1410302), sin pedir `SOLEDOBAJA` (vacía en DESARROLLO).
- [x] 4.6 Alta de artículo desde `abm/funeraria_art` (`Insertar_Art_Ind`, 15 argumentos). Verificación: el artículo se
      graba sin error.
      **Fuera del change (decisión del desarrollador, 2026-11-13).** Riesgo bajo: en Plenitud el SP no cambió y en
      DESARROLLO se verificó que los 6 parámetros nuevos tienen `DEFAULT NULL` (`RDB$DEFAULT_SOURCE`).
- [x] 4.7 Guardar en `abm/retiro_finado` (control 10038866) y en `abm/funeraria_reg_civ` (control 10038617) sobre un
      servicio con acciones configuradas. Verificación: se crean las filas de `ACCION_SEPELIO_SERV_SEP` sin error y la
      respuesta del webservice trae `RESULTADO` y `OUTPUT_PARAM`.
      **Fuera del change (decisión del desarrollador, 2026-11-13).** Riesgo bajo: el SP solo suma la salida
      `OUTPUT_PARAM` (misma lógica) y esos formularios no leen la respuesta; en Plenitud corrió en 5 conversiones sin -11.
- [x] 4.8 En una conversión exitosa (4.2 o 4.3), verificar que se crearon las acciones del servicio
      (`ACCION_SEPELIO_SERV_SEP` del `COD_SERVICIO_SEPELIO` generado). En DESARROLLO es comportamiento nuevo: el SP
      anterior no las creaba.
      **Fuera del change (decisión del desarrollador, 2026-11-13).** En plenitud-test no hay acciones configuradas (0 filas
      en las 5 tablas de acciones); la llamada a `PROC_CREAR_ACCIONES_X_SERV_SEP` corrió sin error en las 5 conversiones.
      Misma salvedad que 4.5 para DESARROLLO (la llamada 7 cubre también esta verificación).
      **Validado en DESARROLLO el 2026-11-13:** el servicio 12564 de la llamada 7 tiene 1 fila en `ACCION_SEPELIO_SERV_SEP`
      (acción 2, 'ORIGEN TIPOS DE SERVICIOS - PARTICULAR', hora 40511).

## 5. Consumidores heredados

- [x] 5.1 Revisar en `abm/llamada_art` y `abm/llamada_cob_paq` (tomarlos si hace falta) cómo manejan la respuesta de
      `Insertar_Llamada_a_Ser_Sep`. Si no muestran `COD_ERROR`/`MSG_ERROR_OS`, presentar al desarrollador el cambio
      equivalente a 3.3 y aplicarlo solo con su ok; si no lo aprueba, dejarlo anotado en la tarea #6720.
      Verificación: decisión registrada en este archivo y, si aplica, eventos modificados, compilados y releídos en frío.
      **Decisión (2026-11-13, desarrollador): queda como pendiente, no se modifican en este change.** Revisado en
      DESARROLLO (`FORM_SCRIPTS` 166095 de `llamada_art` y 166081 de `llamada_cob_paq`): el callback de éxito de
      `Insertar_Llamada_a_Ser_Sep` no mira `COD_ERROR`/`MSG_ERROR_OS`; ante un -17 (u otro error del SP) mostraría
      "Se genero el servicio sepelio exitosamente con nro: undefined" y llamaría a `servicioSepelio(undefined)`. Con la
      macro `SOLEDOBAJA` configurada el -17 no se dispara. Se deja anotado en la tarea #6720 con el comentario de 6.1.

## 6. Plenitud

- [x] 6.1 Dejar documentado en la tarea #6720 (comentario, con ok del desarrollador) que en Plenitud hay que configurar
      `SOLEDOBAJA = 5000` y que `PROC_LLAMADA_A_SERVICIO_SEP` y `PROC_CREAR_ACCIONES_X_SERV_SEP` suben por el
      repositorio de migraciones (los otros 3 SPs nivelados y las columnas ya existen allí). Verificación: comentario publicado o anotado como pendiente manual.
      **No se publica (decisión del desarrollador, 2026-11-13).** El conector de tickets no respondía y el desarrollador
      decidió no comentar en la tarea. En plenitud-test ya quedaron aplicados la macro (5000) y los 2 SPs con el
      consolidado `db-scripts/consulta_llamadas_cc/plenitud-test/plenitud-test-dm-ticket-73413.sql`.

## 7. Testing automatizado (Playwright)

- [x] 7.1 `consulta_llamadas_cc`, `llamada_art` y `llamada_cob_paq` ya están en `playwright/formularios.json`: el smoke
      genérico los cubre, no hay spec nuevo. Correr `npm test -- -g "consulta_llamadas_cc"` (y los otros dos si se
      tocaron en 5.1). Verificación: smoke en verde. No valida el circuito de conversión, que se cubre en la sección 4.
