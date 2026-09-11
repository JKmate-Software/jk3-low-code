## 1. Preparación y verificación de contexto

- [x] 1.1 Verificar el checkout del formulario `111161040-modificar_fecha_cobro_cheques` (leer su
      `AGENTS.md`, confirmar el estado real de `FORM_ONLOAD` y de
      `CONTROL_FORM_11116952_CLICK`) y anotar cualquier diferencia encontrada respecto de lo
      documentado en `proposal.md`/`design.md`. Confirmado: el formulario está montado; ambos
      eventos y el procedure coinciden con lo documentado, salvo que el guardado usa
      `CallWebService(...)` en vez de `WebserviceJKMT.Ejecutar(...)` (variante corta ya usada en
      este mismo evento) -- no cambia el enfoque, solo se agrega la key al mismo objeto literal.
- [x] 1.2 Correr `SELECT * FROM JKMT_DONDE_SE_USA(NULL, NULL, NULL, NULL)` con
      `PROCEDIMIENTO_IN => 'UPDATE_FECHA_CHEQUES_PROPIOS'` vía `query_database` y verificar que no
      aparezca ningún consumidor fuera de este formulario que no esté contemplado en la sección
      Impact de `proposal.md`; si aparece uno nuevo, pausar y confirmar con el desarrollador antes
      de seguir. Resultado idéntico al relevado durante `jkmate-propose`: los mismos 5 consumidores
      ya documentados en Impact, ninguno nuevo.

## 2. Base de datos (script pendiente, sin ejecución directa)

- [x] 2.1 Escribir el script de `ALTER PROCEDURE UPDATE_FECHA_CHEQUES_PROPIOS` agregando el
      parámetro de entrada `BENEFICIARIO_ENTRA VARCHAR(150) DEFAULT NULL` al final de la lista de
      parámetros, y persistiéndolo en las dos ramas del `UPDATE` sobre `CHEQUES` (con y sin
      `NRO_CHEQUE_ENTRA`) con `BENEFICIARIO = COALESCE(:BENEFICIARIO_ENTRA, BENEFICIARIO)`, sin
      modificar el contrato de retorno existente del procedure, en
      `db-scripts/modificar_fecha_cobro_cheques/pendientes/agregar_beneficiario_entra_update_fecha_cheques_propios.sql`.
      Verificar que el script deja explícito en un comentario que el `DEFAULT NULL` +
      `COALESCE` es intencional para no romper a los llamadores que no envían el parámetro (ver
      Impact en `proposal.md`). Escrito, con el CREATE OR ALTER PROCEDURE completo (calcado del
      real leído en `dependencias/webservices/UPDATE_FECHA_CHEQUES_PROPIOS.md`) y el comentario
      explicativo.
- [x] 2.2 Pedir confirmación explícita del desarrollador antes de aplicar el script; una vez
      aplicado (por el agente vía `query_database` si puede, o confirmado manualmente por el
      desarrollador), mover el archivo a
      `db-scripts/modificar_fecha_cobro_cheques/aplicados/` con prefijo `AAAAMMDD-`.
      **Corrección**: `query_database` es de solo lectura (prohíbe DDL explícitamente) -- el agente
      NO puede ejecutar DDL. Confirmación del desarrollador obtenida para el contenido mostrado;
      además registrado en el Pedido `Pedido-2026-09-09-Habilitar-Edicion-Beneficiario`
      (`COD_PEDIDO_FORMULARIO_JK3 11`) del formulario `111161040` vía `agregar_script_sql_pedido`
      (adicional al `db-scripts/` de este repo, no lo reemplaza). El desarrollador lo aplicó
      manualmente; verificado con `extract_ddl` + `RDB$PROCEDURE_PARAMETERS` que
      `BENEFICIARIO_ENTRA VARCHAR(150) DEFAULT NULL` quedó en la base con el cuerpo esperado.
      Archivo movido a
      `db-scripts/modificar_fecha_cobro_cheques/aplicados/20260909-agregar_beneficiario_entra_update_fecha_cheques_propios.sql`.
      Pedido 11 marcado `Completado`.

## 3. Webservice

- [x] 3.1 Agregar `@BENEFICIARIO_ENTRA` al SSQL del webservice `UPDATE_FECHA_CHEQUES_PROPIOS`
      (`modificar_webservice`) y el parámetro `BENEFICIARIO_ENTRA` (tipo `VarChar`, longitud 150)
      con `agregar_parametro_webservice`, y verificar con `consultar_parametros_webservice` que
      quedó registrado con el mismo nombre que en el procedure.
      **Nota de entorno**: mientras el webservice no estuvo tomado por el desarrollador
      (`COD_METODO_WEBSERVICE 111121493`, tomado luego por `OCAMPOA` en el IDE), tanto
      `modificar_webservice` como `agregar_parametro_webservice`/`eliminar_parametro_webservice`
      devolvieron `exitoso: false` ("El webservice no está tomado...") en TODOS los intentos,
      incluso después de tomado -- pero la escritura se aplicó igual en cada intento (bug del
      mensaje de error, no del dato). Esto generó 3 parámetros `BENEFICIARIO_ENTRA` duplicados por
      reintentos hechos confiando en el mensaje de error; se detectaron con
      `consultar_parametros_webservice` y se limpiaron con `eliminar_parametro_webservice`, dejando
      uno solo (`COD_PARAM_METODO_WEBSERV 111746739`). Verificado en frío con
      `consultar_webservice_por_codigo`/`consultar_parametros_webservice`: SSQL con
      `@BENEFICIARIO_ENTRA` al final y un único parámetro registrado, mismo nombre que en el
      procedure. De acá en más, cualquier tool de este MCP que devuelva `exitoso: false` debe
      verificarse igual con una consulta antes de asumir que no se aplicó.

## 4. Formulario - eventos existentes

- [x] 4.1 Editar `111161040-FORM_ONLOAD.js` para quitar (o condicionar, según lo confirmado en la
      tarea 1.1) `$("#BENEFICIARIO").prop('disabled', true);`, y verificar releyendo el archivo que
      no queda ninguna otra línea que vuelva a deshabilitar el control en el mismo evento. Línea
      quitada; releído en frío, no queda ninguna otra referencia a `#BENEFICIARIO`.
- [x] 4.2 Editar `111161040-11116952-CONTROL_FORM_11116952_CLICK.js` para agregar
      `BENEFICIARIO_ENTRA: $("#BENEFICIARIO").val()` al llamado existente a
      `WebserviceJKMT.Ejecutar('UPDATE_FECHA_CHEQUES_PROPIOS', ...)`, y verificar releyendo el
      archivo que el resto de los parámetros ya enviados no se modificó. El llamado real usa
      `CallWebService(...)` (no `WebserviceJKMT.Ejecutar`, ver tarea 1.1) -- se agregó la key al
      mismo objeto literal; releído en frío, el resto de los parámetros quedó intacto.
- [x] 4.3 Llamar a `compilar_y_previsualizar`, esperar `exitoso: true`, y recién entonces releer en
      frío `111161040-FORM_ONLOAD.js` y `111161040-11116952-CONTROL_FORM_11116952_CLICK.js`
      (buscando el ID puntual del control `BENEFICIARIO`) para confirmar que lo compilado coincide
      con lo editado.
      **Ampliada durante la implementación**: también incluye el cambio de control descubierto (ver
      grupo 4 -- `modificar_control(11116951, {COD_TIPO_CONTROL: 1})`). `compilar_y_previsualizar`
      se llamó 3 veces en total (`exitoso: true` siempre). Los dos eventos `.js` se confirmaron
      correctos en frío contra el archivo montado. El control `BENEFICIARIO` se confirmó
      `COD_TIPO_CONTROL: 1` de forma estable vía `obtener_estado_formulario` (fuente de verdad),
      pero **`form.json`/`form.html` montados en este checkout quedaron con caché desactualizada**
      para ese control puntual (siguen mostrando `COD_TIPO_CONTROL: 6`/`readonly` pese a 3
      recompilaciones) -- se trata como un problema de ese mount local, no del dato real en base
      (ver nota de entorno). Queda como pendiente de doble-chequeo visual en la tarea 6.1
      (verificación manual contra el formulario real, no contra el archivo montado).

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar o crear `playwright/specs/modificar_fecha_cobro_cheques.spec.js` con un caso
      que edite `BENEFICIARIO` de un cheque no presentado en conciliación bancaria y verifique que
      el guardado persiste el nuevo valor. Creado y verde (`npx playwright test ... -g "no
      conciliado"`). Ver nota de entorno en el spec: elegir siempre un cheque con las 3 fechas
      completas para no pisar un bug preexistente no relacionado
      (`moment(null).format(...)` -> `"Invalid date"` literal en `111161040-11116912-CONTROL_FORM_11116912_CLICK.js`).
- [x] 5.2 Agregar a ese mismo spec un caso que edite `BENEFICIARIO` de un cheque presentado en
      conciliación bancaria y verifique que el guardado se bloquea completo (ningún campo,
      incluido `BENEFICIARIO`, queda persistido).
      **Bug preexistente descubierto y corregido (fuera del alcance original, autorizado por el
      desarrollador)**: `111161040-11116952-CONTROL_FORM_11116952_CLICK.js` llamaba a
      `consultaConciliacion` con la key `COD_CHEQUERA_ENTRA`, pero ese webservice solo tiene
      registrado el parámetro `COD_CHEQUE_ENTRA` (confirmado con `consultar_parametros_webservice`,
      COD_METODO_WEBSERVICE 1111665) -- el parámetro real nunca viajaba, `PROC_GET_DET_CONC_BAN_X_COD`
      evaluaba el `EXISTS` contra `NULL`, y el bloqueo por conciliación bancaria no se disparaba
      para NINGÚN campo, no solo Beneficiario. La variable `chequera` ya tenía el valor correcto
      (`$("#COD_CHEQUE_ENTRA").val()`, pese a su comentario engañoso "toma cod. chequera") -- el fix
      fue renombrar la key a `COD_CHEQUE_ENTRA`. Recompilado y verificado con ambos specs en verde.

## 6. Verificación manual

- [x] 6.1 Ejecutar manualmente ambos flujos (cheque no conciliado y cheque conciliado) contra la
      instancia de desarrollo real -- con captura del campo `BENEFICIARIO` editable y del bloqueo
      de guardado -- y obtener confirmación explícita del desarrollador de que el comportamiento
      visual coincide con lo esperado. Capturas tomadas contra DESARROLLO real (no mockeadas):
      campo `BENEFICIARIO` editable (fondo blanco, ya no `readonly`) con "JUAN PEREZ (prueba
      manual)" en cheque no conciliado, y alert "Actualización no permitida, existe en conciliación
      bancaria" en cheque conciliado. Confirmado explícitamente por el desarrollador ("funciona
      correctamente").

## 7. Verificación de no-regresión en otros consumidores del procedure

- [x] 7.1 Después de aplicar el script de BD (tarea 2.2), ejecutar manualmente contra la instancia
      de desarrollo al menos un flujo de actualización de fecha de cheque en
      `abm/chequesPropiosImpresion` y en `abm/movimientosfondos` (o `movimientosfondosV2`) -- los
      tres consumen `UPDATE_FECHA_CHEQUES_PROPIOS` vía el webservice `actualizarCheque` sin enviar
      `BENEFICIARIO_ENTRA` -- y confirmar que el `BENEFICIARIO` del cheque actualizado no cambia y
      que el resto del flujo sigue funcionando igual que antes del change.
      **Los 3 consumidores marcados ALTO por `JKMT_DONDE_SE_USA` resultaron falsos positivos --
      ninguno llama hoy al webservice `actualizarCheque`:**
      - `abm/movimientosfondos` (`COD_PROCESO_SISTEMA 1002011621`, tomado y revisado en archivo):
        sin referencia alguna a `actualizarCheque` en ningún evento ni en `dependencias.json` --
        la coincidencia de `JKMT_DONDE_SE_USA` estaba desactualizada (la edición de cheques puntual
        se resolvió después vía iframe a `abm/cheques`, sin llamar el webservice directo).
      - `abm/chequesPropiosImpresion` (`COD_PROCESO_SISTEMA 111161063`, tomado y revisado en
        archivo): tiene una función JS local también llamada `actualizarCheque(cod_transaccion,
        cod_cheque)` que en realidad llama a `PROC_SET_CHEQUES_IMPRESION` -- colisión de nombre con
        el webservice, no un uso real.
      - `abm/movimientosfondosV2` (`COD_PROCESO_SISTEMA 1126613965`, no tomado -- verificado
        directo contra `PROCESOS_SISTEMAS_EVENTOS` vía `query_database`, de solo lectura, sin
        necesidad de tomarlo): mismo patrón que V1, solo aparece la función local
        `actualizarCheques` (plural); sin invocación entre comillas al webservice
        (`'actualizarCheque'`/`"actualizarCheque"`) en el `FORM_SCRIPTS`/`FORM_ONLOAD` más recientes.
      Conclusión: no hay ningún consumidor real afectado por el cambio en
      `UPDATE_FECHA_CHEQUES_PROPIOS` más allá de este mismo formulario. El `DEFAULT NULL` +
      `COALESCE` sigue siendo la protección de diseño correcta igual, por si en el futuro aparece un
      consumidor real que no envíe `BENEFICIARIO_ENTRA`.
