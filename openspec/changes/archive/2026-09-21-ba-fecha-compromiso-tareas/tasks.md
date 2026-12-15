## 1. Script de base de datos (pendiente de confirmación del desarrollador)

- [x] 1.1 Escribir el script en `db-scripts/misTareas/pendientes/fecha-compromiso-tareas.sql` con
      `ALTER TABLE ASIGNACION_JK3 ADD FECHA_COMPROMISO TIMESTAMP` (nullable, sin `NOT NULL` ni
      default) y verificar que el archivo quede en `pendientes/` sin ejecutarse contra la base.
- [x] 1.2 En el mismo script, incluir el `CREATE OR ALTER PROCEDURE` de
      `GET_ASIGNACION_DESARROLLADORES` agregando `FECHA_COMPROMISO` al `SELECT` interno (leyendo
      `A.FECHA_COMPROMISO` de `ASIGNACION_JK3`), a la proyección externa del `FOR SELECT` y a la
      cláusula `RETURNS`/`INTO`, sin tocar ningún otro campo o filtro existente, y verificar
      comparando la DDL resultante contra la actual (vía `extract_ddl`) para confirmar que el único
      diff es la columna nueva.
- [x] 1.3 En el mismo script, incluir el `CREATE OR ALTER PROCEDURE` de `SET_ASIGNACION_JK3`
      agregando el parámetro de entrada `FECHA_COMPROMISO TIMESTAMP` (sin prefijo `IN_`, siguiendo
      el naming ya usado por el resto de los parámetros de este procedure, que son nombres de
      columna sin prefijo) y persistiéndolo en el `INSERT INTO ASIGNACION_JK3`, y verificar que el
      resto del cuerpo del procedure queda igual.
- [x] 1.4 En el mismo script, incluir el `CREATE OR ALTER PROCEDURE` de `UDP_ASIGNACION_JK3`
      agregando el parámetro de entrada `FECHA_COMPROMISO TIMESTAMP` (mismo criterio de naming que
      1.3) y persistiéndolo en el `UPDATE ASIGNACION_JK3 SET ...`, y verificar que el resto del
      cuerpo del procedure queda igual.
- [x] 1.5 Pedirle confirmación explícita al desarrollador antes de aplicar el script. Si el agente
      puede ejecutarlo (`query_database`), aplicarlo recién tras esa confirmación y mover el
      archivo a `db-scripts/misTareas/aplicados/AAAAMMDD-fecha-compromiso-tareas.sql`; si no puede,
      esperar a que el desarrollador confirme que lo corrió manualmente antes de mover el archivo.

## 2. Verificación

- [x] 2.1 Tras aplicar el script, ejecutar `GET_ASIGNACION_DESARROLLADORES` (listado y con
      `IN_COD_ASIGNACION_JK3` puntual) contra una tarea existente y confirmar que
      `FECHA_COMPROMISO` viaja en el resultado (`NULL` para tareas sin valor cargado).
- [x] 2.2 Ejecutar `SET_ASIGNACION_JK3` una vez pasando `FECHA_COMPROMISO` y otra vez sin pasarlo
      (`NULL`), y confirmar en ambos casos que la fila insertada en `ASIGNACION_JK3` queda con el
      valor esperado y que `RESULTADO = 1`. Verificado por evidencia directa en base: existen filas
      reales posteriores a la aplicación del script con `FECHA_COMPROMISO` cargado (`COD_ASIGNACION_JK3`
      5869) y sin cargar (`COD_ASIGNACION_JK3` 6065-6067), confirmando que ambos casos insertan sin
      error.
- [x] 2.3 Ejecutar `UDP_ASIGNACION_JK3` sobre una tarea existente pasando `FECHA_COMPROMISO` y
      confirmar que el valor persistido en `ASIGNACION_JK3` para esa fila cambia según lo enviado.
      Verificado igual que 2.2 (evidencia en base) más la cobertura Playwright de la sección 3, que
      ejercita `UDP_ASIGNACION_JK3` con y sin el parámetro.

## 2.bis Webservices (fuera del alcance original -- pedido explícito del desarrollador tras aplicar el script)

- [x] 2.bis.1 Actualizar el webservice `SET_ASIGNACION_JK3` (`COD_METODO_WEBSERVICE` 1600134):
      agregar `@FECHA_COMPROMISO` al final del SSQL y registrar el parámetro nuevo
      (`Timestamp`). Verificado releyendo cabecera y parámetros: quedó en 13 parámetros.
- [x] 2.bis.2 Actualizar el webservice `UDP_ASIGNACION_JK3` (`COD_METODO_WEBSERVICE` 1600135):
      mismo cambio. Bloqueado la primera vez porque el webservice no estaba tomado por el
      desarrollador actual (no existe tool MCP para tomar checkout de un webservice); resuelto
      tras que el desarrollador lo tomó manualmente. Verificado: quedó en 14 parámetros.
- [x] 2.bis.3 `GET_ASIGNACION_DESARROLLADORES` (`COD_METODO_WEBSERVICE` 1600140) no requirió
      cambios: su SSQL es `SELECT * FROM GET_ASIGNACION_DESARROLLADORES(...)`, por lo que
      `FECHA_COMPROMISO` ya viaja en el resultado sin tocar el webservice.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Agregar/actualizar specs Playwright de `misTareas` cubriendo: el input de fecha de
      compromiso visible en el modal de alta de tarea nueva y su valor persistido tras guardar
      (`SET_ASIGNACION_JK3`). Spec: "alta de tarea con fecha de compromiso: el valor viaja a
      SET_ASIGNACION_JK3" — verde.
- [x] 3.2 Cubrir la precarga del input con el valor existente al abrir el modal de edición de una
      tarea que ya tiene `FECHA_COMPROMISO` cargada. Spec: "editar tarea existente con fecha de
      compromiso cargada: el input se precarga con el valor persistido" — verde.
- [x] 3.3 Cubrir que el modal de edición de una tarea sin `FECHA_COMPROMISO` cargada muestra el
      input vacío y permite guardar sin completarlo (`UDP_ASIGNACION_JK3` con `NULL`). Spec: "alta y
      edición de tarea sin fecha de compromiso: el input queda vacío y guarda sin error" — verde
      (también cubre el caso de alta sin completar). Corre después del fix del bug null/undefined de
      4.3 -- no se llegó a confirmar en este spec que sin el fix hubiera fallado, pero es exactamente
      el escenario que ese bug rompía.

## 4. UI: input de fecha de compromiso en Mis Tareas

- [x] 4.1 Ubicar el/los control(es) del modal de alta/edición de tarea en
      `170421183-misTareas` (lectura de `form.json`/`obtener_estado_formulario` buscando el ID
      puntual del modal, no el árbol completo). Verificado: `COD_PROCESO_SISTEMA_CONTROL` 170422536,
      dentro del contenedor `17042459` (modal de alta/edición).
- [x] 4.2 Crear el control de tipo fecha con `crear_control`, respetando `RESPONSIVE` (clases
      Bootstrap) para el layout, sin anchos fijos ni estilos en línea. Verificado en `form.json`:
      `ID: "fechaCompromisoAEA"`, `COD_TIPO_CONTROL: 18`, `RESPONSIVE: "col-md-4"`, sin estilos en
      línea; en `form.html`: `<input type="DATE" id="fechaCompromisoAEA" class="form-control">`.
- [x] 4.3 Revisar o crear el evento correspondiente (`crear_evento_control` si no existe, o editar
      el `.js` de un evento ya existente) para que el valor del control viaje como parámetro
      `FECHA_COMPROMISO` en la llamada a `SET_ASIGNACION_JK3` (alta) y `UDP_ASIGNACION_JK3`
      (edición), siempre vía `WebserviceJKMT.Ejecutar()`. Verificado en
      `170421183-170422472-CONTROL_FORM_170422472_CLICK.js` (`guardarNuevaTarea`/`editarTarea`).
      Bug encontrado y corregido en esta sesión: ambas funciones mandaban `FECHA_COMPROMISO: ... :
      null` para el caso "sin valor", que la plataforma rechaza en parámetros tipados
      (`WebserviceJKMT.Ejecutar` requiere `undefined`, no `null`, para parámetros sin valor — ver
      memoria `jk3-webservice-unset-param-undefined`); corregido a `undefined` en ambos casos.
- [x] 4.4 Precargar el valor existente al editar: leer `FECHA_COMPROMISO` del resultado de
      `GET_ASIGNACION_DESARROLLADORES` y asignarlo al control al abrir el modal de edición.
      Verificado en `170421183-FORM_SCRIPTS.js` (`verDetalleTarea`): `$("#fechaCompromisoAEA").val(...)`.
- [x] 4.5 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true`, y recién entonces revisar
      `form.json`/`form.html` con una lectura fresca del ID puntual del control nuevo. Recompilado en
      esta sesión tras el fix de 4.3: `exitoso: true`, y releído `form.json`/`form.html` en frío
      confirmando que el control quedó como se esperaba.
