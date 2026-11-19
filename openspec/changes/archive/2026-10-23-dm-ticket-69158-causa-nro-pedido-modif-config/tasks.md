## 1. Verificaciones previas

- [x] 1.1 Con `firebird-plenitud` (solo lectura), extraer `PROC_REGENERAR_VENTA_SS` y determinar si escribe en tablas definitivas (`CONFIG_CUOTAS_PERIODICAS` y detalle) o solo en temporales (`*_TEMP`). Registrar el resultado en `design.md` (D5): si solo toca temporales, quitar el punto de grabación de `continuarRegenerarVenta()` (task 4.6) y actualizar el escenario "Retiro Venta" del spec `generacion_servicios_sociales/registro-modificaciones-afiliacion` antes de seguir. Verificación: conclusión escrita en `design.md`. **Resultado:** solo temporales; punto de grabación quitado.
- [x] 1.2 Con `firebird-plenitud`, comparar `JKMT_RECUPERAR_CERTIF`, `PROC_BAJA_CERTIFICADO` y `PROC_GET_TODOS_BAJA_CONFIG` contra DESARROLLO (`extract_ddl`); anotar en `design.md` (Riesgos) cualquier diferencia que afecte los puntos de grabación de D5. Verificación: nota en `design.md`, aunque sea "sin diferencias relevantes".
- [x] 1.3 Tomar el formulario `1000010134-ConsultaMostradorServiciosSociales` en esta instancia (`tomar_formulario_inspeccion`) y coordinar con el desarrollador 111748 la edición de `BTN_OBTENER_AFI_CLICK` (modificado el 2026-10-13). Verificación: la carpeta `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/` está montada con su `AGENTS.md`, y el desarrollador confirmó la coordinación.

## 2. Base de datos

- [x] 2.1 Crear tabla `LOG_MODIF_CONFIGS`, secuencia `GEN_LOG_MODIF_CONFIGS`, índice `IDX_LOG_MODIF_CONFIGS_CFG_FEC` y trigger `LOG_MODIF_CONFIGS_BI` con `db-scripts/generacion_servicios_sociales/pendientes/01-tabla-log-modif-configs.sql`. Verificación: script movido a `aplicados/` y `SELECT` sobre `RDB$RELATIONS`/`RDB$TRIGGERS` devuelve los objetos.
- [x] 2.2 Crear `PROC_INS_LOG_MODIF_CONFIG` con `db-scripts/generacion_servicios_sociales/pendientes/02-sp-ins-log-modif-config.sql`. Verificación: script en `aplicados/`; el procedure existe en `RDB$PROCEDURES`.
- [x] 2.3 Crear `PROC_GET_LOG_MODIF_CONFIG` con `db-scripts/generacion_servicios_sociales/pendientes/03-sp-get-log-modif-config.sql`. Verificación: script en `aplicados/`; `SELECT * FROM PROC_GET_LOG_MODIF_CONFIG(<cod>, CURRENT_DATE, CURRENT_DATE)` corre sin error (vacío).

## 3. Webservices

- [x] 3.1 Crear el webservice `PROC_INS_LOG_MODIF_CONFIG` con `crear_webservice_desde_procedure`, linkearlo a 111161007 con `linkear_webservice_formulario` y declararlo en `dependencias/dependencias.json` de ese formulario. Verificación: aparece en `listar_webservices_del_formulario` y `consultar_parametros_webservice` muestra `P_COD_CONFIGURACION`, `P_COD_USUARIO`, `P_CAUSA`, `P_NRO_PEDIDO`.
- [x] 3.2 Crear el webservice `PROC_GET_LOG_MODIF_CONFIG` con `crear_webservice_desde_procedure`, linkearlo a 1000010134 con `linkear_webservice_formulario` y declararlo en su `dependencias/dependencias.json`. Verificación: aparece en `listar_webservices_del_formulario` y sus parámetros son `P_COD_CONFIGURACION`, `P_FECHA_DESDE`, `P_FECHA_HASTA`.

## 4. Generación de Servicios Sociales (111161007) — estructura y JS

- [x] 4.1 Con `crear_control`, crear `PANEL_DATOS_MODIF` (DIV, `RESPONSIVE` `col-md-12`, título "Datos de la modificación", `VISIBLE` desactivado) como primer hijo de `CP1_CONTROL_FORM_11258234` (ubicarlo con `mover_control` si hace falta), y dentro `txtCausaModif` (TEXT, `col-md-8`, longitud 200, título "Causa *") y `txtNroPedidoModif` (TEXT, `col-md-4`, longitud 20, título "N° Pedido *").
- [x] 4.2 Confirmar en `relaciones_controles` de `skills/esquema-eventos.json` que el tipo de control TEXT admite `keyup`, y crear con `crear_evento_control` el evento de `txtNroPedidoModif` que elimina todo carácter no dígito (`$(this).val($(this).val().replace(/\D/g, ""))`).
- [x] 4.3 `compilar_y_previsualizar` (exitoso) y relectura en frío de `form.json`/`form.html` buscando `PANEL_DATOS_MODIF`, `txtCausaModif` y `txtNroPedidoModif`: panel dentro de `CP1_CONTROL_FORM_11258234` en primera posición, y el panel se puede mostrar luego con `.show()` (si `VISIBLE` desactivado lo renderiza de forma que no se puede mostrar, aplicar el fallback de D6: panel visible + `.hide()` en `FORM_ONLOAD.js` para no-Plenitud, y recompilar). **Resultado:** `VISIBLE` no está implementada en el motor (`esquema-propiedades.json`): se aplicó el fallback de D6 (panel creado sin `VISIBLE`, se oculta por JS en 4.4).

- [x] 4.4 En `eventos/111161007-FORM_SCRIPTS.js` agregar la variable global `BAJA_AUTOMATICA = false` y las funciones `esModifRegistrable()`, `validarDatosModificacion()`, `registrarModificacion(codConfiguracion)` (invoca `PROC_INS_LOG_MODIF_CONFIG` con `_cod_usuario`), `mostrarPanelModificacion()` y `limpiarDatosModificacion()` según D3. Llamar a `mostrarPanelModificacion()` al final de `CargarDtsContrato()` y a `limpiarDatosModificacion()` + ocultar panel y `BAJA_AUTOMATICA = false` en `limpiarFormulario()`. Verificación: relectura en frío del `.js` completo contra el original (no se perdió código).
- [x] 4.5 En `GenerarCertificado()`: llamar a `registrarModificacion(codConfiguacion)` después del guardado exitoso (`PROC_GUARDAR_CUOPER_DE_TEMPO` y resto) y antes de `PROC_GET_TODOS_BAJA_CONFIG`; poner `BAJA_AUTOMATICA = true` justo antes de `iniciarBaja()`. Verificación: relectura en frío; la grabación queda solo en la rama de éxito.
- [x] 4.6 En `continuarBaja()`: en el callback de éxito de `PROC_BAJA_CERTIFICADO`, `registrarModificacion(...)` solo si `!BAJA_AUTOMATICA`. Verificación: relectura en frío.
- [x] 4.7 Agregar `if (!validarDatosModificacion()) return;` al inicio de `CONTROL_FORM_111121519_CLICK`, `BTNRENOVACION_CLICK` (antes de `PROC_RENOVAR_CONFIG_USU`), `BTNRECUPERO_CLICK` (rama Plenitud, antes del `BSConfirm`), `BREGENERARCONTRATO_CLICK` (antes de abrir `#modalRegenerarVenta`) y `DDARBAJACONTRATO_CLICK` (antes de abrir `#modalBaja`, que además pone `BAJA_AUTOMATICA = false`). Verificación: relectura en frío de cada `.js`.
- [x] 4.8 `compilar_y_previsualizar` (exitoso) tras los cambios de JS y verificación en frío de que `form.json` sigue conteniendo los controles de 4.1.

## 5. Consulta Mostrador Servicios Sociales (1000010134) — estructura y JS

- [x] 5.1 Leer `AGENTS.md` del formulario. Con `crear_control`, crear en `CONTROL_FORM_111747183`, debajo de `GRILLA_AFI`, el título `LBL_MODIF_AFI` ("Modificaciones registradas") y la grilla `GRILLA_MODIF_AFI` (`col-md-12`), ambos con `VISIBLE` desactivado (fallback D6: visibles + `.hide()` en el onLoad para no-Plenitud).
- [x] 5.2 Con `agregar_columna_grilla`, agregar a `GRILLA_MODIF_AFI` las columnas `FECHA_HORA` "Fecha-Hora", `USUARIO` "Usuario", `CAUSA` "Causa", `NRO_PEDIDO` "N° Pedido".
- [x] 5.3 `compilar_y_previsualizar` (exitoso) y relectura en frío de `form.json`/`form.html` buscando `LBL_MODIF_AFI` y `GRILLA_MODIF_AFI` con sus 4 columnas, ubicados después de `GRILLA_AFI`.
- [x] 5.4 En el onLoad del formulario, mostrar `LBL_MODIF_AFI`/`GRILLA_MODIF_AFI` solo si `existePrecompilador("PRJ_PLENITUD")`. En `BTN_OBTENER_AFI_CLICK`, dentro del callback de éxito de `PROC_HIST_COTITULAR_PLAN_XFEC` (asíncrono, `WebserviceJKMT.Ejecutar`), después de cargar `GRILLA_AFI` y solo en Plenitud, invocar `PROC_GET_LOG_MODIF_CONFIG` con `#TXTCOD_CONFIG` y las mismas fechas, formatear `FECHA_HORA` con `moment` a `DD/MM/YYYY HH:mm` y cargar con `FuncionesGrillas.llenarGrilla("GRILLA_MODIF_AFI", ...)`. Escribir cada evento completo y releerlo en frío contra el original. Verificación: relectura sin pérdida de código.
- [x] 5.5 `compilar_y_previsualizar` (exitoso) tras los cambios de JS.

## 6. Testing automatizado (Playwright)

- [x] 6.1 ~~Ambos formularios ya están en `playwright/formularios.json` (`111161007` y `1000010134`): el smoke genérico los cubre, no hay spec que escribir. Correr `npm test -- -g "generacion_servicios_sociales"` y `npm test -- -g "ConsultaMostradorServiciosSociales"` (toolchain externo, nunca `npm install` en el repo). Verificación: ambos en verde (exit 78 = entorno inalcanzable, reportar).~~ **Anulada** (2026-10-20, decisión del desarrollador: no hace falta correr el smoke de Playwright en este change).

## 7. Verificación manual (requiere confirmación del desarrollador)

- [x] 7.1 En DESARROLLO sin `PRJ_PLENITUD`: 111161007 y la pestaña Cambios de 1000010134 se ven y funcionan igual que antes (sin panel ni grilla nuevos, `PROC_GET_LOG_MODIF_CONFIG` no se invoca). Confirmación con captura o descripción explícita.
- [x] 7.2 Con `PRJ_PLENITUD` activo: panel visible solo con afiliación existente; N° Pedido descarta no-dígitos; cada botón de 4.7 bloquea con campos vacíos; Generar Certificado, Renovación y Recupero graban una sola fila; baja manual graba una fila y la baja automática no agrega otra; las altas no graban. Regeneración (graba una sola fila, al generar el certificado posterior) solo si se puede probar (el SP no existe en DESARROLLO). Confirmación con captura o descripción explícita.
- [x] 7.3 Con `PRJ_PLENITUD` activo, en 1000010134: Obtener carga `GRILLA_MODIF_AFI` con las filas generadas en 7.2, la más reciente primero, incluyendo una del día de Fecha hasta. Confirmación con captura o descripción explícita.

## 8. Ajustes de diseño (post-validación)

- [x] 8.1 Con `modificar_control`, cambiar `RESPONSIVE` de `PANEL_DATOS_MODIF` (111161007) a `col-md-6 ml-auto ms-auto` (compatible Bootstrap 4 y 5; `offset-md-6` se probó primero y no funcionó por el `margin: 0px` inline del wrapper). `txtCausaModif` sigue en `col-md-8` y `txtNroPedidoModif` en `col-md-4`, relativos al panel.
- [x] 8.2 `compilar_y_previsualizar` 111161007 (exitoso) y relectura en frío de `form.html`: el wrapper de `PANEL_DATOS_MODIF` tiene `col-md-6 ml-auto ms-auto` y conserva sus dos hijos en el orden Causa, N° Pedido.
- [x] 8.3 En 1000010134: `crear_control` PANEL `PANEL_MODIF_AFI` ("Modificaciones registradas", `col-md-12`) dentro de `CONTROL_FORM_111747183`, después de `GRILLA_AFI`; `mover_control` de `GRILLA_MODIF_AFI` adentro del panel; `eliminar_control` de `LBL_MODIF_AFI`.
- [x] 8.4 En `eventos/1000010134-FORM_ONLOAD.js`, reemplazar las dos líneas que ocultan `LBL_MODIF_AFI` y `GRILLA_MODIF_AFI` por una que oculta el wrapper de `PANEL_MODIF_AFI` en no-Plenitud. Escribir el evento completo y releerlo en frío contra el original.
- [x] 8.5 `compilar_y_previsualizar` 1000010134 (exitoso) y relectura en frío de `form.json`/`form.html`: `LBL_MODIF_AFI` no existe; `PANEL_MODIF_AFI` se renderiza como `card` con header "Modificaciones registradas", contiene `GRILLA_MODIF_AFI` con sus 4 columnas y está después de `GRILLA_AFI`.
- [x] 8.6 Verificación manual (requiere confirmación del desarrollador): con `PRJ_PLENITUD`, Causa y N° Pedido quedan en la mitad derecha y el título de Consulta Mostrador se ve como encabezado de card con la grilla adentro; sin `PRJ_PLENITUD` no se ve nada nuevo.

## 9. Cambios pedidos por el cliente (2026-10-20, ver D9 de `design.md`)

> Las secciones 1–8 quedan como historial de la primera implementación. Donde contradicen a esta sección (Causa en texto libre, grilla en la pestaña Cambios con rango de fechas), vale esta sección.

**Base de datos** (scripts en `db-scripts/generacion_servicios_sociales/pendientes/`, se aplican en orden y con confirmación explícita del grupo vía `jkmate-apply`)
- [x] 9.1 Extraer con `extract_ddl` el DDL actual de `LOG_MODIF_CONFIGS`, `PROC_INS_LOG_MODIF_CONFIG` y `PROC_GET_LOG_MODIF_CONFIG` y guardarlo en `db-scripts/generacion_servicios_sociales/rollback/`. Verificación: los 3 objetos están en `rollback/`.
- [x] 9.2 Aplicar `04-alter-log-modif-configs-agregar-cat-mensaje.sql`: `DELETE FROM LOG_MODIF_CONFIGS`, agregar `COD_CATEGORIA_MENSAJE INTEGER NOT NULL` y la FK `FK_LOG_MODIF_CONFIGS_CAT_MSJ` → `CAT_MENSAJE`. Verificación: script en `aplicados/`; `RDB$RELATION_FIELDS` muestra la columna y `RDB$RELATION_CONSTRAINTS` la FK.
- [x] 9.3 Aplicar `05-sp-ins-log-modif-config.sql`: `P_CAUSA` → `P_COD_CATEGORIA_MENSAJE INTEGER`, con validación de nulo/inexistente. Verificación: script en `aplicados/`; `RDB$PROCEDURE_PARAMETERS` muestra la firma nueva.
- [x] 9.4 Aplicar `06-sp-get-log-modif-config.sql`: solo `P_COD_CONFIGURACION`; `CAUSA` sale de `CAT_MENSAJE.CATEGORIA` y además se devuelve `COD_CATEGORIA_MENSAJE`. Verificación: script en `aplicados/`; `SELECT * FROM PROC_GET_LOG_MODIF_CONFIG(<cod>)` corre sin error.
- [x] 9.5 Aplicar `07-alter-log-modif-configs-quitar-causa.sql`: `DROP CONSTRAINT CHK_LOG_MODIF_CONFIGS_CAUSA` y `DROP CAUSA`. Verificación: script en `aplicados/`; `CAUSA` ya no figura en `RDB$RELATION_FIELDS`.

**Webservices**
- [x] 9.6 `PROC_INS_LOG_MODIF_CONFIG`: `eliminar_parametro_webservice` `P_CAUSA` + `agregar_parametro_webservice` `P_COD_CATEGORIA_MENSAJE`. `PROC_GET_LOG_MODIF_CONFIG`: `eliminar_parametro_webservice` `P_FECHA_DESDE` y `P_FECHA_HASTA`. Verificación: `consultar_parametros_webservice` de ambos coincide con la firma de los SPs.

**Generación de Servicios Sociales (111161007)**
- [x] 9.7 `eliminar_control` de `txtCausaModif`. Después, `crear_control` de `ddlCausaModif` (SELECTDATASET, tipo 17, `col-md-8`, título "Causa *", dataset `SELECT COD_CATEGORIA_MENSAJE, CATEGORIA FROM PROC_GET_CAT_MENSAJE ORDER BY CATEGORIA` (SP existente, sin filtro, por CTRL-01), clave `COD_CATEGORIA_MENSAJE`, descripción `CATEGORIA`) en `PANEL_DATOS_MODIF`, antes de `txtNroPedidoModif` (`mover_control` si hace falta).
- [x] 9.8 En `eventos/111161007-FORM_SCRIPTS.js`, cambiar `validarDatosModificacion()` (Causa seleccionada en `#ddlCausaModif`), `registrarModificacion()` (`P_COD_CATEGORIA_MENSAJE: $("#ddlCausaModif").val()` en vez de `P_CAUSA`) y `limpiarDatosModificacion()` (resetear el combo). Antes, `grep` para confirmar que no queda ninguna referencia a `txtCausaModif` en `eventos/`. Verificación: relectura en frío del `.js` completo contra el original, sin pérdida de código.
- [x] 9.9 `compilar_y_previsualizar` 111161007 (exitoso) y relectura en frío de `form.json`/`form.html`: `txtCausaModif` no existe; `ddlCausaModif` es el primer hijo de `PANEL_DATOS_MODIF` (antes de `txtNroPedidoModif`) y trae las opciones de `CAT_MENSAJE`.

**Consulta Mostrador Servicios Sociales (1000010134)**
- [x] 9.10 `mover_control` de `PANEL_MODIF_AFI` (con `GRILLA_MODIF_AFI` adentro) a `TAB_CONTACTOS_ACTUAL`, como último hijo. **Resultado:** el último hijo por `ORDEN` es `grillamensajes` (6), no `CONTROL_FORM_100801125` (Cargar, 4); el panel quedó con `ORDEN` 7, después de `grillamensajes`. Ojo con la semántica de `nuevoControlAnteriorId`: deja el control antes del indicado.
- [x] 9.11 En `eventos/1000010134-FORM_SCRIPTS.js`, agregar `cargarModificacionesAfiliacion(codConfiguracion)` (D9). En `$("#TAB_TAB_CONTACTOS").click`, `limpiarGrilla("GRILLA_MODIF_AFI")` y llamarla solo si `existePrecompilador("PRJ_PLENITUD")` y hay `#txtcodclie` y `#TXTCOD_CONFIG`. Además, limpiar `GRILLA_MODIF_AFI` donde hoy se limpian `grillamensajes`/`grillaMensajesHistorial`. En `eventos/1000010134-111747186-BTN_OBTENER_AFI_CLICK.js`, quitar el bloque Plenitud de `PROC_GET_LOG_MODIF_CONFIG`. Escribir cada evento completo y releerlo en frío contra el original. El onLoad no cambia.
- [x] 9.12 `compilar_y_previsualizar` 1000010134 (exitoso) y relectura en frío de `form.json`/`form.html`: `PANEL_MODIF_AFI` está dentro de `TAB_CONTACTOS_ACTUAL`, después de `grillamensajes`, con `GRILLA_MODIF_AFI` y sus 4 columnas; `CONTROL_FORM_111747183` ya no lo contiene.

**Verificación manual** (requiere confirmación del desarrollador)
- [x] 9.13 Con `PRJ_PLENITUD`, en 111161007:
  - Causa es una lista con las categorías de `CAT_MENSAJE`.
  - Los botones de 4.7 bloquean si no hay Causa elegida.
  - Una modificación graba la fila con el código de la categoría.
- [x] 9.14 Con `PRJ_PLENITUD`, en 1000010134:
  - Al entrar a Contactos con una afiliación, en "Titular actual" se ven todas sus modificaciones con el nombre de la categoría, la más reciente primero.
  - La pestaña Cambios solo carga `GRILLA_AFI`.
- [x] 9.15 Sin `PRJ_PLENITUD`, ninguno de los dos formularios muestra nada nuevo y no se invoca `PROC_GET_LOG_MODIF_CONFIG`.

## 10. Ajuste del cliente (2026-10-21, ver D10 de `design.md`): la Renovación no valida ni registra

> Donde las secciones 4, 7 y 9 incluyen la Renovación entre los botones que validan o graban (4.5, 4.7, 7.2, 9.13), vale esta sección.

**Generación de Servicios Sociales (111161007)**
- [x] 10.1 En `eventos/111161007-100841065-BTNRENOVACION_CLICK.js`, quitar `if (!validarDatosModificacion()) return;`. Verificación: relectura en frío del evento completo contra el original; solo falta esa línea.
- [x] 10.2 En `eventos/111161007-FORM_SCRIPTS.js`, dentro de `GenerarCertificado(esRenovacion)`, llamar a `registrarModificacion(codConfiguacion)` solo si `!esRenovacion`. Verificación: relectura en frío del `.js` completo contra el original, sin pérdida de código.
- [x] 10.3 `compilar_y_previsualizar` 111161007 (exitoso).

**Verificación manual** (requiere confirmación del desarrollador)
- [x] 10.4 Con `PRJ_PLENITUD`, sobre una afiliación existente:
  - Generar Certificado con Renovación funciona con Causa y N° Pedido vacíos y no graba ninguna fila en `LOG_MODIF_CONFIGS`, tampoco si se abre la baja automática.
  - Generar Certificado, Recupero, Retiro Venta y Dar de baja siguen bloqueando sin Causa o N° Pedido y siguen grabando su fila.
  - **Resultado (2026-10-21, confirmado por el desarrollador):** la renovación avanzó sin pedir Causa ni N° Pedido hasta `PROC_RENOVAR_CONFIG_USU`, que falló en DESARROLLO porque falta la categoría 201 de `CAT_MENSAJE` (ajena a este change). La no-grabación se dio por verificada por revisión de código (`if (!esRenovacion)` en `GenerarCertificado()`), sin prueba en pantalla.

## 11. Ajuste del cliente (2026-10-22, ver D11 de `design.md`): N° Pedido alfanumérico y registro opcional en la Renovación

> Donde las secciones 4, 9 y 10 dicen "solo dígitos" o que la renovación nunca graba (4.2, 10.1, 10.2, 10.4), vale esta sección.

**Base de datos** (scripts en `db-scripts/generacion_servicios_sociales/pendientes/`, se aplican en orden y con confirmación explícita del grupo vía `jkmate-apply`)
- [x] 11.1 Extraer con `extract_ddl` el DDL actual de `LOG_MODIF_CONFIGS` (incluido `CHK_LOG_MODIF_CONFIGS_PEDIDO`) y de `PROC_INS_LOG_MODIF_CONFIG` y guardarlo en `db-scripts/generacion_servicios_sociales/rollback/`. Verificación: los 2 objetos están en `rollback/`.
- [x] 11.2 Aplicar `08-alter-log-modif-configs-check-pedido-alfanumerico.sql`: `DROP CONSTRAINT CHK_LOG_MODIF_CONFIGS_PEDIDO` y `ADD CONSTRAINT CHK_LOG_MODIF_CONFIGS_PEDIDO CHECK (NRO_PEDIDO SIMILAR TO '[A-Z0-9\-]+' ESCAPE '\')`. Verificación: script en `aplicados/`; `RDB$CHECK_CONSTRAINTS`/`RDB$TRIGGERS` muestra la regla nueva.
- [x] 11.3 Aplicar `09-sp-ins-log-modif-config.sql` (`CREATE OR ALTER`, misma firma): `UPPER(TRIM())`, validación `SIMILAR TO '[A-Z0-9\-]+' ESCAPE '\'` y mensajes de D11. Verificación: script en `aplicados/`; `SELECT * FROM PROC_INS_LOG_MODIF_CONFIG(<cfg>, <usu>, <cat>, 'AB 12')` y `'AB/12'` devuelven `RESULTADO = 0` sin insertar.
- [x] 11.4 Actualizar `db-scripts/generacion_servicios_sociales/consolidado/dm-ticket-69158-log-modif-configs-consolidado.sql` con el CHECK y el SP nuevos y una nota en la cabecera: en una base donde ya se corrió la versión anterior, correr `08` y `09` en su lugar. Verificación: el consolidado coincide con el DDL de DESARROLLO después de 11.2 y 11.3.

**Generación de Servicios Sociales (111161007)**
- [x] 11.5 Reescribir completo `eventos/111161007-1117412406-txtNroPedidoModif_KEYUP.js`: pasar a mayúsculas y filtrar a `[A-Z0-9-]`. Verificación: relectura en frío.
- [x] 11.6 En `eventos/111161007-FORM_SCRIPTS.js`, agregar `hayDatosModificacion()` y `validarDatosModificacionOpcional()` (D11) en la región "Datos de la modificación", y en `GenerarCertificado()` cambiar `if (!esRenovacion)` por `if (!esRenovacion || hayDatosModificacion())`. Verificación: relectura en frío del `.js` completo contra el original, sin pérdida de código.
- [x] 11.7 En `eventos/111161007-100841065-BTNRENOVACION_CLICK.js`, agregar `if (!validarDatosModificacionOpcional()) return;` después del control de `#txtCodConfiguracion` y antes del spinner y de `PROC_RENOVAR_CONFIG_USU`. Verificación: relectura en frío del evento completo.
- [x] 11.8 `compilar_y_previsualizar` 111161007 (exitoso).

**Verificación manual** (requiere confirmación del desarrollador)
- [x] 11.9 Con `PRJ_PLENITUD`, sobre una afiliación existente:
  - N° Pedido pasa a mayúsculas, acepta guion y descarta otros símbolos; una modificación con `AB-12` graba la fila y se ve en Consulta Mostrador.
  - Renovación con los dos campos vacíos: renueva sin fila. Con los dos cargados: renueva y graba una sola fila (también con baja automática). Con uno solo: avisa y no renueva.
  - La renovación depende de que exista la categoría 201 de `CAT_MENSAJE` en DESARROLLO (ver 10.4); si no se resuelve, el registro en la renovación queda verificado por revisión de código.
  - **Resultado (2026-10-22/23, confirmado por el desarrollador):** probado en `plenitud-test` (allí existe la categoría 201), con los scripts `08` y `09` aplicados a mano por el desarrollador sobre la versión del 2026-10-21, afiliación 382211. `ped-2026/01 a` quedó `PED-202601A`; Generar Certificado con `PED-001` grabó una fila (`COD_LOG_MODIF_CONFIG` 4); la renovación con un solo dato avisó y no renovó; con los dos datos grabó una sola fila `REN-001` (5); sin datos no grabó nada (el log siguió en 4 filas); Consulta Mostrador › Contactos › Titular actual mostró `REN-001`, `PED-001` y `5454554` en ese orden. Filas verificadas en la base con consultas de solo lectura.
