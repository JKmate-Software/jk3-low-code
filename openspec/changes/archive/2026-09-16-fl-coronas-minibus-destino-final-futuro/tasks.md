## 1. Base de datos (pendiente de confirmación)

- [x] 1.1 Escribir el script en `db-scripts/funeraria_des_fin/pendientes/coronas-minibus-servicio-sepelio.sql` con:
  - `ALTER TABLE SERVICIO_SEPELIO ADD CANTIDAD_CORONAS INTEGER DEFAULT 0`
  - `ALTER TABLE SERVICIO_SEPELIO ADD UTILIZA_MINIBUS SMALLINT DEFAULT 0`
  - `CREATE OR ALTER PROCEDURE PROC_INGRESAR_DATOS_SERV_CALLE` agregando los parámetros de entrada `CANTIDAD_CORONAS INTEGER` y `UTILIZA_MINIBUS SMALLINT`, y sumando ambas columnas al `UPDATE ... SET` existente sobre `SSE` (sin tocar el resto de la lógica ni el contrato de retorno `COD_ERROR`)
- [x] 1.2 Mostrarle el script al desarrollador y esperar confirmación explícita antes de ejecutarlo (no ejecutar con `query_database` ni ninguna otra tool sin esa confirmación)
- [x] 1.3 Una vez confirmado y ejecutado, mover el archivo a `db-scripts/funeraria_des_fin/aplicados/` con prefijo `AAAAMMDD-` (fecha real de aplicación)
- [x] 1.4 **Descubierto durante testing (fuera del alcance original de esta task/design.md):**
      `PROC_GET_DATOS_SERVICIO_CALLE` (el procedure que envuelve el webservice `Get_Ser_Calle_Ser_Sep`,
      usado por `cargarDatos()` en `FORM_SCRIPTS.js` para repintar el formulario al abrir un servicio)
      nunca seleccionaba `CANTIDAD_CORONAS`/`UTILIZA_MINIBUS` de `SERVICIO_SEPELIO`. Confirmado con
      Playwright: el guardado persiste ambos valores correctamente en la tabla (verificado con
      `query_database`), pero al recargar el formulario `txtCanCor`/`chkMinibus` quedan vacíos porque
      el procedure de lectura nunca los trae de vuelta — sin este fix, la Task 4.4 (pintado on-load)
      nunca puede funcionar. Escribir el script en
      `db-scripts/funeraria_des_fin/pendientes/coronas-minibus-get-datos-servicio-calle.sql` con
      `CREATE OR ALTER PROCEDURE PROC_GET_DATOS_SERVICIO_CALLE` agregando `CANTIDAD_CORONAS`/
      `UTILIZA_MINIBUS` al `RETURNS` y al primer `SELECT ... INTO` (mismo bloque que ya lee
      `GRABADO_PLACA`/`SOLDADURA_METALICA`/`RETIRAR_CRISTO`/`MISA_INHUMACION` de `SERVICIO_SEPELIO`),
      sin tocar ningún otro campo/join/bloque del procedure.
- [x] 1.5 Mostrarle el script al desarrollador y esperar confirmación explícita antes de ejecutarlo
      — el desarrollador lo ejecutó directamente contra la instancia.
- [x] 1.6 Una vez confirmado y ejecutado, mover el archivo a `db-scripts/funeraria_des_fin/aplicados/`
      con prefijo `AAAAMMDD-` (`20260916-coronas-minibus-get-datos-servicio-calle.sql`, verificado con
      `extract_ddl` que el `RETURNS`/`SELECT...INTO` de `PROC_GET_DATOS_SERVICIO_CALLE` quedó con
      los 2 campos nuevos), y se re-corrió el test de persistencia de Playwright (Task 6.1) — pasa.

## 2. Webservices

- [x] 2.0 **Descubierto durante implementación (fuera del texto original de estas tasks,
      confirmado con el desarrollador):** `agregar_parametro_webservice` exige que el nombre del
      parámetro ya aparezca como `@NOMBRE` en el SSQL del webservice. Se agregó `@CANTIDAD_CORONAS`
      y `@UTILIZA_MINIBUS` al final del SSQL de `Insertar_Dest_Final` (`COD_METODO_WEBSERVICE
      1003841`) e `Insertar_Dest_Final_Futuro` (`COD_METODO_WEBSERVICE 1118581`) con
      `modificar_webservice`. Ambas llamadas devolvieron `exitoso: false` ("El webservice no está
      tomado por el desarrollador actual") pero la escritura se aplicó igual (mismo bug de mensaje
      ya documentado en el change `2026-09-09-amo-habilitar-edicion-beneficiario-cheques-propios`)
      — verificado releyendo con `consultar_webservice_por_nombre` que el SSQL de ambos quedó con
      los 2 tokens nuevos al final.
- [x] 2.1 Agregar el parámetro `CANTIDAD_CORONAS` (Integer) al webservice `Insertar_Dest_Final` con `agregar_parametro_webservice`
- [x] 2.2 Agregar el parámetro `UTILIZA_MINIBUS` (Integer/Smallint según catálogo de tipos del webservice) al webservice `Insertar_Dest_Final` con `agregar_parametro_webservice`
- [x] 2.3 Agregar los mismos 2 parámetros (`CANTIDAD_CORONAS`, `UTILIZA_MINIBUS`) al webservice `Insertar_Dest_Final_Futuro` con `agregar_parametro_webservice`
- [x] 2.4 Verificar con `consultar_webservice_por_nombre` que ambos webservices quedaron con la firma alineada al nuevo `PROC_INGRESAR_DATOS_SERV_CALLE`
      Verificado: `Insertar_Dest_Final` (1003841) tiene 35 parámetros (incluye `CANTIDAD_CORONAS`/`UTILIZA_MINIBUS`,
      sin duplicados) y `Insertar_Dest_Final_Futuro` (1118581) tiene 34 (idem), ambos con el SSQL
      alineado al procedure actualizado.

## 3. Controles del formulario

- [x] 3.1 Crear el DIV contenedor nuevo (ID `DIVCORMINI`), **hijo de `CONTROL_FORM_10039383`** (`COD_PROCESO_SIST_CONTROL_PADRE = 10039383`, panel "Cortejo y Agenda de Vehículos"), hermano de `CONTROL_FORM_1123468`, con `crear_control`
- [x] 3.2 Crear el control `txtCanCor` ("Cantidad de Coronas", INPUT INT / tipo de control 24) dentro de `DIVCORMINI` con `crear_control`
- [x] 3.3 Crear el control `chkMinibus` ("Utiliza Minibus", INPUT CHECK / tipo de control 2) dentro de `DIVCORMINI` con `crear_control`
      **Descubierto durante implementación:** `crear_control` devolvió `exitoso: false` con
      `{"RESULTADO":null,"MENSAJE":null}` en todas las llamadas de esta sección (mismo bug de mensaje
      que en la task 2.0, pero acá además sin devolver el ID nuevo) — el control se creaba igual del
      lado del servidor, visible recién tras `compilar_y_previsualizar` + `obtener_estado_formulario`.
      Por reintentar sin saberlo se crearon 2 `DIVCORMINI` duplicados y un DIV suelto de prueba en la
      raíz del formulario; se eliminaron con `eliminar_control` (`11258223`, `11258224`) apenas se
      detectaron, dejando un único `DIVCORMINI` (`11258222`). Las `propiedades` (`ID`, `COD_TIPO_CONTROL`)
      pasadas en la misma llamada tampoco se aplicaron cuando el bug se dispara — se corrigieron después
      con `modificar_control` (`ID: DIVCORMINI`/`txtCanCor`/`chkMinibus`, `COD_TIPO_CONTROL: 24` en
      `txtCanCor`). Verificado en frío con `obtener_estado_formulario` y en `form.html`
      (`txtCanCor` renderiza `<input type="number">`, `chkMinibus` renderiza `<input type="checkbox">`).

## 4. Eventos

- [x] 4.1 En `eventos/100384967-FORM_ONLOAD.js`, dentro del bloque `if (existePrecompilador("PRJ_FUTURO"))` ya existente (líneas 93-113): eliminar la línea `$("#CONTROL_FORM_10008357").hide();` (ya no corresponde ocultar el DIV padre)
- [x] 4.2 En el mismo bloque, agregar `$("#CONTROL_FORM_10039383").show();` (revierte para estos clientes el `.hide()` incondicional de la línea 3) y `$("#CONTROL_FORM_1123468").hide();` (oculta de una sola vez Vehículos/Kilometraje/Cortejo/Agenda preexistentes, dejando visibles solo los 2 campos nuevos dentro del panel) — sin tocar `$("#CONTROL_FORM_10008332").hide();` ni la lógica de `chkMis`/`DIVMISA` del mismo bloque. No hace falta mostrar/ocultar `DIVCORMINI` explícitamente: hereda la visibilidad de `CONTROL_FORM_10039383`
- [x] 4.3 En `eventos/100384967-FORM_SCRIPTS.js`: al armar el objeto `parametros` que se envía a `WebserviceJKMT.Ejecutar`, agregar la lectura de `$("#txtCanCor").val()` como `CANTIDAD_CORONAS` y de `$("#chkMinibus").prop('checked')` (convertido a `1`/`0`) como `UTILIZA_MINIBUS`, para que viajen tanto cuando se invoca `Insertar_Dest_Final` como `Insertar_Dest_Final_Futuro`
- [x] 4.4 En el `onLoad` de datos existentes (donde se pintan `txtCanCar`/`txtCanFur`/etc. desde `resultados[0]`, ~línea 158-163 de `FORM_SCRIPTS.js`), agregar el pintado de `$("#txtCanCor").val(resultados[0].CANTIDAD_CORONAS)` y `$("#chkMinibus").prop('checked', resultados[0].UTILIZA_MINIBUS === 1)`

## 5. Compilación y verificación

- [x] 5.1 Ejecutar `compilar_y_previsualizar` y esperar `exitoso: true`
- [x] 5.2 Releer `form.json`/`form.html` en frío (buscar `DIVCORMINI`, `txtCanCor`, `chkMinibus`) y confirmar que existen con las propiedades esperadas
- [x] 5.3 Con `capturar_vista_previa_formulario`, confirmar visualmente que el panel nuevo queda ubicado a continuación de "Vehículos" y no en un lugar inesperado del layout
      `capturar_vista_previa_formulario` no está disponible en esta instancia (`DesignerBaseUrl` no
      configurado) — confirmado visualmente por el desarrollador directo en el diseñador ("se ve bien").

## 6. Testing automatizado (Playwright)

- [x] 6.1 Actualizar `playwright/specs/funerariaDestinoFinal.spec.js`: agregar un caso que, con la instancia local configurada con `PRJ_FUTURO`, cargue un valor en "Cantidad de Coronas" y tilde "Utiliza Minibus", guarde, y verifique que persisten (releyendo el registro)
      **Descubierto durante testing:** requirió el fix de la task 1.4-1.6 (`PROC_GET_DATOS_SERVICIO_CALLE`
      no traía de vuelta estos 2 campos) y un fix en el helper `abrirServicio()` del spec (esperar la
      respuesta de `Get_Ser_Calle_Ser_Sep` antes de tipear — si no, `cargarDatos()` pisaba el valor
      recién tipeado). Corrido contra la instancia real: pasa.
- [x] 6.2 Agregar un caso que confirme que, sin `PRJ_FUTURO`, los controles nuevos no están visibles y el panel Vehículos + Cortejo/Agenda siguen visibles igual que antes de este change
      **Corrección de alcance (confirmada con el desarrollador):** el panel Vehículos preexistente
      NUNCA fue visible a través de `CONTROL_FORM_10039383` para clientes sin `PRJ_FUTURO` (ocultación
      incondicional preexistente en `FORM_ONLOAD.js` línea 3, no tocada por este change) — corregido
      en `spec.md`. El test verifica que ambos (campos nuevos y contenido preexistente) quedan
      ocultos por igual. Corrido contra la instancia real: pasa.
- [x] 6.3 Agregar un caso de regresión que confirme que los 5 campos preexistentes del panel Vehículos (`txtCanCar`/`txtCanFur`/`txtCanPor`/`txtCanAco`/`txtCanRem`) se siguen guardando sin cambios
      **Descubierto durante testing (bug preexistente, no tocado por este change, confirmado con el
      desarrollador que queda fuera de alcance):** `CARROZA`/`PORTA`/`REMIS`/`FURGON_SANITARIO`/
      `CANTIDAD_ACOMPANANTES` no persisten en `SERVICIO_SEPELIO` pese a llegar correctamente en el
      payload de guardado y a que el procedure responde éxito — no se encontró trigger que lo explique
      (se revisaron los triggers `UPDATE`/`AFTER UPDATE` de `SERVICIO_SEPELIO`, ninguno toca estas
      columnas). El test quedó acotado a verificar el payload de guardado saliente (no hace round-trip
      contra la base). Corrido contra la instancia real: pasa.

## 7. Verificación manual

- [x] 7.1 Si la instancia local no tiene un cliente con `PRJ_FUTURO` ya configurado para probar en Playwright, validar manualmente contra una instancia que sí lo tenga, con captura de pantalla del panel nuevo visible/oculto según corresponda
      Task 6.1 valida el circuito completo contra la instancia real forzando `PRJ_FUTURO` vía
      Playwright (`_PRECOMPILADORES`, no hay cliente `PRJ_FUTURO` configurado localmente). Confirmado
      visualmente por el desarrollador directo en el diseñador ("se ve bien").
