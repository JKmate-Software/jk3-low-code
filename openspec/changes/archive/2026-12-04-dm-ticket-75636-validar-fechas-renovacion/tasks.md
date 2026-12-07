## 0. Preparación

- [x] 0.1 Tomar el formulario `1115810223-actualizacionImporteSolicitudesPlanes` con
  `jkmate-form-checkout` (hoy no está montado) y leer su `AGENTS.md`. Verificar que existe
  `JK3-ADA/Forms/1115810223-actualizacionImporteSolicitudesPlanes/eventos/` con el `.js` de
  `BTNGRABARRENOVACION_CLICK` y que su código coincide con la versión 2026-11-06 descripta en
  design.md (Context).

## 1. Base de datos

- [x] 1.1 Aplicar en DESARROLLO
  `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/proc_list_config_renov_incomp.sql`
  (objeto nuevo, sin rollback), con la confirmación del flujo de `jkmate-apply`. Verificar con
  `extract_ddl` (`procedure`, `PROC_LIST_CONFIG_RENOV_INCOMP`) que existe con los 7 parámetros de
  entrada y las 11 salidas.
- [x] 1.2 Probar el SP en DESARROLLO con un `SELECT * FROM PROC_LIST_CONFIG_RENOV_INCOMP(NULL, ...)` y
  verificar que devuelve una fila con `RESULTADO` 0. Después, con una sesión real de
  `TEMP_VARIABLES_SERV_SOC`, verificar que no devuelve filas cuando la sesión no tiene configuraciones
  incompletas.

## 2. Webservice

- [x] 2.1 `crear_webservice_desde_procedure` con `PROC_LIST_CONFIG_RENOV_INCOMP` linkeado a 1115810223.
  Verificar con `consultar_parametros_webservice` que los parámetros quedaron registrados como
  `P_SESION`, `P_COD_CONFIG_DESDE`, `P_COD_CONFIG_HASTA`, `P_FORZAR_CAMBIO`,
  `P_INCLUIR_CAMBIO_PRECIO`, `P_INCLUIR_CAMBIO_PLAN` y `P_COD_CONTRATO_SS`, y que el webservice
  aparece en `dependencias/dependencias.json`.

## 3. Estructura (tools MCP)

- [x] 3.1 `crear_control`: MODAL (33) `modalRenovIncompletas` en la raíz (padre 0, como
  `modalImportarCsvConfig`), con título "Configuraciones con datos de renovación incompletos" y,
  adentro, un texto fijo: "No se renovó ninguna configuración. Corregí los datos de las
  configuraciones listadas y volvé a grabar la renovación."
  _Implementado (1117412588, `CLASE` `modal-xl`): el título quedó "Configuraciones con datos de renovación
  faltantes" porque `TITULO` admite 50 caracteres; el texto va en el HTMLBOX (29) `avisoRenovIncompletas`
  (1117412589, en `TEXTO`), ubicado antes de la grilla._
- [x] 3.2 `crear_control`: SELGRID (20) `GRILLA_RENOV_INCOMPLETAS` dentro de `modalRenovIncompletas`.
  Con `agregar_columna_grilla`, sumar las columnas de design.md D3 en este orden: `COD_CONFIGURACION`,
  `COD_CONTRATO_SS`, `COD_CLIENTE`, `NOMBRE_CLIENTE`, `FECHA_ULTIMA_RENOVACION`,
  `FECHA_PROXIMA_RENOVACION`, `PERIODO_RENOVACION`, `TIEMPO_PERIODO_CUOTA_RENOV` y `MOTIVO`. Las
  numéricas con `jk_Numero` y las de fecha con formato de fecha.
  _Implementado (1117412590, con buscador): las fechas se formatean en JS antes de llenar la grilla
  (`prepararConfigRenovIncompletas`, excepción de EVT-03 para grillas de solo lectura), vacías si son nulas._
- [x] 3.3 `compilar_y_previsualizar` hasta `exitoso: true`. Con una lectura en frío de `form.json`,
  buscar `modalRenovIncompletas` y `GRILLA_RENOV_INCOMPLETAS` y confirmar tipo, padre y columnas. En
  `form.html`, confirmar que el modal se renderiza como diálogo Bootstrap y la grilla como tabla.

## 4. Eventos

- [x] 4.1 En `FORM_SCRIPTS`, agregar la función `validarDatosRenovacion(onOk)` de design.md D4. Escribir
  el código completo (archivo `.js` o `crear_evento_formulario` `SCRIPTS`) y releerlo en frío contra
  el original para confirmar que no se perdió ninguna función existente (`seleccionarItems`,
  `actualizarTablaTemporal`, `filtroCsvConfig`...).
- [x] 4.2 Reescribir `BTNGRABARRENOVACION_CLICK`: mantener las validaciones de rango, llamar a
  `validarDatosRenovacion` y, en su `onOk`, ejecutar la llamada actual a `PROC_GRABAR_ACTPREMAS_SS`
  con los mismos parámetros (`alert(error)` pasa a `BSAlert`). Comentar la versión anterior con fecha.
  Releer en frío y confirmar que `PROC_GRABAR_ACTPREMAS_SS` se llama solo dentro de `onOk`.
- [x] 4.3 `compilar_y_previsualizar` hasta `exitoso: true` y releer los dos `.js` y `eventos.json`
  para confirmar que se guardaron (memoria: compilar aunque sean eventos existentes).

## 5. Testing automatizado (Playwright)

- [x] 5.1 El formulario ya está en `playwright/formularios.json` (el smoke genérico cubre que carga
  sin errores). En `playwright/specs/actualizacionImporteSolicitudesPlanes.spec.js`, agregar un caso
  que intercepte `PROC_LIST_CONFIG_RENOV_INCOMP` devolviendo una fila de ejemplo y verifique que, al
  hacer click en `btnGrabarRenovacion`, se abre `modalRenovIncompletas` con esa fila y no se pide
  `PROC_GRABAR_ACTPREMAS_SS`. Agregar otro caso con respuesta vacía que verifique que sí se pide.
  Correr con `npm test -- -g "actualizacionImporteSolicitudesPlanes"` y confirmar que está en verde.
  _Dada por cumplida por el desarrollador (04/12/2026): los dos casos nuevos pasan. La suite del formulario
  tiene 3 fallas ajenas a este change, ninguna sobre `btnGrabarRenovacion`: el smoke (spinner2 intercepta
  clicks solo con workers en paralelo; pasa solo), "cambio de plan masivo" (corte en `bsmsg-confirm`, pendiente
  en la task 3.1 de dm-perf-seleccionar-items-grilla-planes) y "modal de Análisis" (la config 624522 no está en
  `GRILLA_ANALISIS` por falta de datos en DESARROLLO)._

## 6. Testing con Claude in Chrome

- [x] 6.1 En DESARROLLO, preparar una sesión con una configuración que tenga `FECHA_ULTIMA_RENOVACION`
  nula. La forma de dejarla nula la confirma el desarrollador antes, porque escribe sobre la base;
  puede usarse `datos-prueba/`. Hacer click en "Grabar renovación" y verificar:
  - el modal muestra la configuración con el motivo y las fechas vacías;
  - `CONFIG_CUOTA_PER_RENOVA` no tiene filas nuevas de la sesión.
  Repetir con la configuración corregida y verificar que la renovación se ejecuta y muestra
  "Datos guardados correctamente."
  _Primera parte verificada en plenitud-test (04/12/2026): sesión 3574450 (2977 configuraciones del CSV del
  ticket, filtro 3574449, Vencimiento 1, Forzar cambio). El modal listó 41 configuraciones incompletas; la
  471917 siguió con sus 2 filas en `CONFIG_CUOTA_PER_RENOVA` y no hubo renovaciones de la sesión. Falta la
  repetición con la configuración corregida._
  _La repetición con datos corregidos no se corrió en plenitud-test para no renovar ahí: por decisión del
  desarrollador queda cubierta por el caso de Playwright "sin configuraciones de renovación incompletas,
  Grabar renovación graba como antes" (5.1)._

## 7. Verificación manual

- [x] 7.1 El desarrollador confirma, con una captura o con una descripción explícita:
  - (a) con un lote grande (miles de configuraciones), la validación no agrega una demora notable
    antes de grabar;
  - (b) el modal y la grilla se leen bien, sin desbordes.
  _Confirmado por el desarrollador (04/12/2026) con la prueba en plenitud-test de 2977 configuraciones: la
  validación no agrega demora notable y el modal y la grilla se leen bien. Pendiente cosmético aparte: la
  columna Motivo sale con espacios al inicio y coma final (TRIM(TRAILING ', ') de Firebird)._
