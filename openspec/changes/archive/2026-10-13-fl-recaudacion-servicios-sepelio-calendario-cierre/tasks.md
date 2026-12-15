## 1. Base de datos

- [x] 1.1 Escribir el script del nuevo stored procedure `PROC_GET_RECAUDACION_SERV_SEP` (ver
      design.md - Decisions) en
      `db-scripts/funeraria_calendario_cierre/pendientes/<fecha>-crear-proc-get-recaudacion-serv-sep.sql`
      — no ejecutarlo contra la base sin confirmación explícita del desarrollador.
- [x] 1.2 Tras confirmación del desarrollador, ejecutar el script (o esperar que el desarrollador
      confirme haberlo aplicado manualmente) y mover el archivo a
      `db-scripts/funeraria_calendario_cierre/aplicados/` con el mismo nombre prefijado por la
      fecha real de aplicación.

## 2. Webservice

- [x] 2.1 Crear el webservice `PROC_GET_RECAUDACION_SERV_SEP` con `crear_webservice_desde_procedure`
      (pasando solo `nombreProcedure`, una vez el SP ya existe en base) y linkearlo al formulario
      `abm/funeraria_calendario_cierre` en la misma llamada.
- [x] 2.2 Verificar con `consultar_webservice_por_nombre` que el parámetro de entrada quedó
      registrado como corresponde (confirmar nombre exacto del parámetro, puede no coincidir
      literal con `P_FECHA_REFERENCIA` del SP — ver gotcha de `jk3-javascript-conventions`).

## 3. Controles del formulario

- [x] 3.1 Crear los 3 controles `HTMLBOX` con `crear_control` en `abm/funeraria_calendario_cierre`
      (recaudación total del mes, recaudación del día, pendiente de cobro), con estilo de color
      diferenciado y `RESPONSIVE` en clases Bootstrap (`col-md-4` o similar), sin anchos fijos.

## 4. Evento de carga

- [x] 4.1 Crear el evento `onLoad` del formulario con `crear_evento_formulario` (si no existe ya
      uno, en cuyo caso se edita el `.js` existente en `eventos/`): invoca
      `WebserviceJKMT.Ejecutar("PROC_GET_RECAUDACION_SERV_SEP", ...)` pasando la fecha vigente del
      calendario de cierre.
- [x] 4.2 En el callback de éxito, formatear cada total con `PROC_GET_FORMATO__MONEDA` (ya
      linkeado al formulario) y actualizar cada HTMLBOX con `$("#ID_CONTROL").html(...)`.

## 5. Compilación y verificación

- [x] 5.1 Ejecutar `compilar_y_previsualizar` y esperar `exitoso: true`.
- [x] 5.2 Releer `form.json`/`form.html` en frío (buscar los IDs puntuales de los 3 controles y
      del evento `onLoad`) y confirmar que los controles y el evento quedaron como se esperaba.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Agregar o actualizar `playwright/specs/funeraria_calendario_cierre.spec.js` (crear el
      archivo si no existe todavía un spec para este formulario) con un caso que abra el
      formulario y verifique que los 3 HTMLBOX muestran un valor no vacío con formato de moneda.
- [x] 6.2 Agregar un caso que, con datos de prueba conocidos (comprobante de servicio de sepelio
      facturado y cobrado en la fecha de prueba), verifique que el valor mostrado coincide con el
      total esperado — para cubrir al menos un escenario de `spec.md` (comprobante cobrado
      directo).

## 7. Verificación manual

- [x] 7.1 Con el desarrollador: validar visualmente el estilo de color/responsive de los 3
      recuadros en al menos dos anchos de pantalla (desktop y mobile), ya que el layout/contraste
      visual no es cubierto por Playwright — pedir confirmación explícita (captura preferible).
