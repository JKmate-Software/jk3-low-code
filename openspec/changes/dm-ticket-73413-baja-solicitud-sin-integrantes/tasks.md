## 1. Rollback previo (objetos existentes que se modifican)

- [ ] 1.1 Extraer con `extract_ddl` de `jk3-DESARROLLO` (envuelto en `SET TERM`) el DDL vigente de
      `PROC_ALTA_BASICA_EXTINTO`, `PROC_GRABAR_ORDEN_SERVICIO`, `PROC_INGRESO_ARTS_SERVICIO_SEP`,
      `PROC_CREAR_ACCIONES_X_SERV_SEP` y `PROC_LLAMADA_A_SERVICIO_SEP` a `db-scripts/consulta_llamadas_cc/rollback/`
      (`02-…`, `03-…`, `04-…`, `05-…`, `07-…-rollback.sql`). Verificación: los 5 archivos existen y conservan la firma
      actual (9, 24, 15, 2 y 9 entradas respectivamente; `PROC_CREAR_ACCIONES_X_SERV_SEP` con salida `OUTPUT_PARAM`).

## 2. Base de datos (DESARROLLO, `db-scripts/consulta_llamadas_cc/pendientes/`, en este orden)

- [ ] 2.1 Columnas `COD_CONFIGURACION`, `COD_CLIENTE_SS`, `ORDEN_SS` en `SERVICIO_SEPELIO_ARTICULOS`:
      `01-servicio-sepelio-articulos-columnas-ss.sql`. Verificación: `RDB$RELATION_FIELDS` las muestra con dominio
      `T_CLAVE_UNICA`.
- [ ] 2.2 Nivelar `PROC_ALTA_BASICA_EXTINTO` (+`NOMBRE_DOS_EXTINTO DEFAULT NULL`): `02-proc-alta-basica-extinto.sql`.
      Verificación: 10 parámetros de entrada en `RDB$PROCEDURE_PARAMETERS`.
- [ ] 2.3 Nivelar `PROC_GRABAR_ORDEN_SERVICIO` (cuerpo Plenitud, +`TIPO_DOCUMENTO_CLIENTE DEFAULT NULL`):
      `03-proc-grabar-orden-servicio.sql`. Verificación: 25 parámetros de entrada.
- [ ] 2.4 Nivelar `PROC_INGRESO_ARTS_SERVICIO_SEP` (cuerpo Plenitud, 6 parámetros nuevos `DEFAULT NULL`):
      `04-proc-ingreso-arts-servicio-sep.sql`. Verificación: 21 parámetros de entrada y
      `SELECT * FROM PROC_INGRESO_ARTS_SERVICIO_SEP(...)` con 15 argumentos sigue siendo válido (lo prepara sin error
      `get-execution-plan` o una llamada de prueba con un servicio de prueba, a criterio del desarrollador).
- [ ] 2.5 Nivelar `PROC_CREAR_ACCIONES_X_SERV_SEP` (cuerpo Plenitud, salidas `RESULTADO` + `OUTPUT_PARAM`):
      `05-proc-crear-acciones-x-serv-sep.sql`. Verificación: 2 entradas y 2 salidas (`RESULTADO`, `OUTPUT_PARAM`) en
      `RDB$PROCEDURE_PARAMETERS`.
- [ ] 2.6 Alta de la macro `SOLEDOBAJA` sin valor: `06-macro-soledobaja.sql`. Verificación:
      `SELECT * FROM CONFIGURACION_GENERAL WHERE MACRO = 'SOLEDOBAJA'` devuelve 1 fila con `TABLA_REFERENCIA =
      'ESTADOS_DEUDAS'` y valores nulos.
- [ ] 2.7 `PROC_LLAMADA_A_SERVICIO_SEP` (base Plenitud + pre-validación -17 + baja de cabecera):
      `07-proc-llamada-a-servicio-sep.sql`. Verificación: compila, `extract_ddl` en frío coincide con el script y la
      firma sigue siendo de 9 entradas / 5 salidas.
- [ ] 2.8 Relevar con `JKMT_DONDE_SE_USA` que no aparecieron consumidores nuevos de los 5 SPs desde el propose (ver
      Impact del proposal). Verificación: misma lista que en `proposal.md`, o `proposal.md` actualizado.

## 3. Formulario `abm/consulta_llamadas_cc` (100384984)

- [ ] 3.1 Tomar el formulario (`tomar_formulario_inspeccion`) y leer su `AGENTS.md`. Verificación: la carpeta
      `JK3-ADA/Forms/100384984-consulta_llamadas_cc/` está montada con `eventos/`.
- [ ] 3.2 Modificar el evento existente click del control 100382891 ("Actualizar y convertir", `CONTROL_FORM_100382891_CLICK`):
      tomar `let codLlamada = $("#lblCodSerSep").val();`, enviarlo como `COD_LLAMADA` a `Set_Cliente_Nuevo_SS_Llamada`,
      llamar `logicaConvertir(codLlamada)` y reemplazar `alert(error)` por `BSAlert(error)`. Escribir el código completo
      en el `.js` del evento (o `crear_evento_control` con el código entero) y releerlo en frío contra el original.
      Verificación: el `.js` releído contiene las 3 modificaciones y el resto del código sin cambios.
- [ ] 3.3 En `FORM_SCRIPTS` (evento de formulario, versión vigente 166036): agregar `mostrarResultadoConversion(resultados)`
      que, si `resultados.length === 0` o `resultados[0].COD_ERROR` está informado, muestra
      `BSAlert(resultados[0].MSG_ERROR_OS || "No se pudo convertir la llamada (código " + COD_ERROR + ")")` y si no,
      mantiene el `BSAlert("Se genero el servicio sepelio exitosamente con nro: " + CODIGO_SER_SEP, "info", ...)` +
      `servicioSepelio(COD_SERVICIO_SEPELIO)`. Usarla en los 6 callbacks de éxito de `Insertar_Llamada_a_Ser_Sep` y
      cambiar sus `alert(error)` por `BSAlert(error)`. Escribir el evento completo y releerlo en frío (es un evento de
      ~2100 líneas: comparar cantidad de líneas y diff contra el original). Verificación: diff limitado a la función
      nueva y a los 6 callbacks.
- [ ] 3.4 `compilar_y_previsualizar` (aunque solo se editaron eventos existentes) y esperar `exitoso: true`; verificar en
      frío `form.json`/`form.html` buscando el control 100382891. Verificación: compilación exitosa y control presente.

## 4. Pruebas en DESARROLLO

- [ ] 4.1 Macro sin valor + llamada cuyo afiliado es el único integrante activo de una configuración: convertir desde
      `abm/consulta_llamadas_cc`. Verificación: alerta con el texto de `SOLEDOBAJA` (-17); sin `EXTINTOS`/`SERVICIO_SEPELIO`
      nuevos (comparar `GEN_ID(GEN_SERVICIO_SEPELIO, 0)` antes y después) y la llamada sin 'Conv.a Servicio'.
- [ ] 4.2 Configurar `SOLEDOBAJA` con un estado `ACTIVA = 0` y repetir 4.1. Verificación: servicio generado;
      `CONFIG_CUOTAS_PERIODICAS` con ese `COD_ESTADO_DEUDA`, `FECHA_BAJA` = `FECHA_DECESO` y `COD_USUARIO_BAJA` del usuario.
- [ ] 4.3 Llamada cuyo afiliado comparte la configuración con otro integrante activo (con la macro sin valor).
      Verificación: conversión exitosa y cabecera sin cambios.
- [ ] 4.4 Llamada con titular fallecido y titular nuevo desde el modal `MODTIT` ("Actualizar y convertir").
      Verificación: `CALL_CENTER_LLAMADAS.COD_CLIENTE_NUEVO_SS` grabado, servicio generado y
      `CONFIG_CUOTAS_PERIODICAS.COD_CLIENTE` = titular nuevo.
- [ ] 4.5 Llamada sin solicitud de servicio social. Verificación: conversión igual que antes; el `CODIGO` del servicio
      sigue la numeración esperada (comparar con el último `SERVICIO_SEPELIO.CODIGO` de la sucursal).
- [ ] 4.6 Alta de artículo desde `abm/funeraria_art` (`Insertar_Art_Ind`, 15 argumentos). Verificación: el artículo se
      graba sin error.
- [ ] 4.7 Guardar en `abm/retiro_finado` (control 10038866) y en `abm/funeraria_reg_civ` (control 10038617) sobre un
      servicio con acciones configuradas. Verificación: se crean las filas de `ACCION_SEPELIO_SERV_SEP` sin error y la
      respuesta del webservice trae `RESULTADO` y `OUTPUT_PARAM`.
- [ ] 4.8 En una conversión exitosa (4.2 o 4.3), verificar que se crearon las acciones del servicio
      (`ACCION_SEPELIO_SERV_SEP` del `COD_SERVICIO_SEPELIO` generado). En DESARROLLO es comportamiento nuevo: el SP
      anterior no las creaba.

## 5. Consumidores heredados

- [ ] 5.1 Revisar en `abm/llamada_art` y `abm/llamada_cob_paq` (tomarlos si hace falta) cómo manejan la respuesta de
      `Insertar_Llamada_a_Ser_Sep`. Si no muestran `COD_ERROR`/`MSG_ERROR_OS`, presentar al desarrollador el cambio
      equivalente a 3.3 y aplicarlo solo con su ok; si no lo aprueba, dejarlo anotado en la tarea #6720.
      Verificación: decisión registrada en este archivo y, si aplica, eventos modificados, compilados y releídos en frío.

## 6. Plenitud

- [ ] 6.1 Dejar documentado en la tarea #6720 (comentario, con ok del desarrollador) que en Plenitud hay que configurar
      `SOLEDOBAJA = 5000` y que `PROC_LLAMADA_A_SERVICIO_SEP` y `PROC_CREAR_ACCIONES_X_SERV_SEP` suben por el
      repositorio de migraciones (los otros 3 SPs nivelados y las columnas ya existen allí). Verificación: comentario publicado o anotado como pendiente manual.

## 7. Testing automatizado (Playwright)

- [ ] 7.1 `consulta_llamadas_cc`, `llamada_art` y `llamada_cob_paq` ya están en `playwright/formularios.json`: el smoke
      genérico los cubre, no hay spec nuevo. Correr `npm test -- -g "consulta_llamadas_cc"` (y los otros dos si se
      tocaron en 5.1). Verificación: smoke en verde. No valida el circuito de conversión, que se cubre en la sección 4.
