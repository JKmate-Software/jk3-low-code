## 1. Preparación (checkout y respaldo)

- [x] 1.1 Tomar el formulario `111161007` `abm/generacion_servicios_sociales` con `jkmate-form-checkout` (solicitud + toma) y verificar que aparece montado en `JK3-ADA/Forms/111161007-generacion_servicios_sociales/`; leer su `AGENTS.md`
- [x] 1.2 Tomar el webservice `PROC_SET_CONFIG_CLI_SERV_ADIC` (COD 111121370) con `jkmate-dep-checkout` y verificar que figura en `listar_metodos_webservice_tomados_vcs`
- [x] 1.3 Extraer el DDL vigente de `PROC_SET_CONFIG_CLI_SERV_ADIC` con `extract_ddl` de `jk3-DESARROLLO` (envuelto en `SET TERM`) a `db-scripts/generacion_servicios_sociales/rollback/alter-proc-set-config-cli-serv-adic-fechas-rollback.sql` y verificar que conserva las 4 fechas como `VARCHAR(15)`

## 2. Base de datos

- [x] 2.1 Aplicar `db-scripts/generacion_servicios_sociales/pendientes/alter-proc-set-config-cli-serv-adic-fechas.sql` en DESARROLLO (flujo de confirmación de `jkmate-apply`) y verificar con `RDB$PROCEDURE_PARAMETERS` que `FECHA_ALTA`, `FECHA_BAJA`, `FECHA_HABILITACION` y `FECHA_VENCIMIENTO_PLAN` quedan `DATE`

## 3. Webservice

- [x] 3.1 Cambiar a `Date` los parámetros `FECHA_ALTA`, `FECHA_BAJA`, `FECHA_HABILITACION` y `FECHA_VENCIMIENTO_PLAN` del webservice 111121370 con `modificar_parametro_webservice` y verificar con `consultar_parametros_webservice` (los otros 14 parámetros y el SSQL sin cambios)

## 4. JS del formulario

- [x] 4.1 En `editarServicio()` enviar `FECHA_ALTA`, `FECHA_HABILITACION`, `FECHA_BAJA` y `FECHA_VENCIMIENTO_PLAN` de la fila de `GRILLASERVICIO` con `moment(valor).format("YYYY-MM-DD")` cuando tienen valor (ojo: `CargarGRILLASERVICIO()` deja `FECHA_BAJA` como texto `DD/MM/YYYY`, así que esa se parsea con `moment(valor, "DD/MM/YYYY")`; las otras tres llegan crudas del SP) y `undefined` cuando no (nunca `null` ni `""`); verificar releyendo en frío la función completa contra el original
- [x] 4.2 En `AgregarSolicitante()` dejar un comentario que indique que las fechas las completa `PROC_SET_CONFIG_CLI_SERV_ADIC` (sin borrar el código comentado existente) y verificar que la función no envía ninguna clave de fecha
- [x] 4.3 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true` y verificar con una lectura fresca de `form.json`/del JS montado que los cambios de 4.1 y 4.2 están presentes

## 5. Verificación funcional en DESARROLLO

- [x] 5.1 Agregar un plan individual a un integrante ya guardado y guardar: verificar por `SELECT` en `CONFIG_CLIENTE_SERV_ADIC` que `FECHA_ALTA` = `FECHA_HABILITACION` = fecha del día
- [x] 5.2 Agregar un integrante nuevo con `FECHA_INGRESO` anterior a hoy, agregarle un plan individual y guardar: verificar que `FECHA_ALTA` = `FECHA_HABILITACION` = `FECHA_INGRESO` del integrante
- [x] 5.3 Cambiar el importe de un plan con fechas desde la grilla de servicios y guardar: verificar que `FECHA_ALTA`, `FECHA_HABILITACION`, `FECHA_BAJA` y `FECHA_VENCIMIENTO_PLAN` no cambian y el importe sí

## 6. Testing

- [x] 6.1 ~~Testing automatizado (Playwright): el formulario `generacion_servicios_sociales` (111161007) ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico (carga del formulario sin errores de consola); correr `npm test -- -g "generacion_servicios_sociales"` y verificar que pasa. No hace falta spec propio~~ **Anulada (2026-12-17):** decisión del desarrollador; la validación se hizo a mano en plenitud-test (tasks 5.1 a 5.3).
- [x] 6.2 ~~Testing con Claude in Chrome (complemento): ejercitar los escenarios 5.1-5.3 sobre la instancia de DESARROLLO y dejar constancia de lo visto en la grilla `GRILLASERVICIO` y en la consulta de verificación~~ **Anulada (2026-12-17):** decisión del desarrollador; los escenarios 5.1 a 5.3 se probaron a mano en plenitud-test.
- [x] 6.3 Verificación manual: confirmación del desarrollador (con captura o descripción de lo visto) de que en Plenitud, tras el despliegue conjunto de SP + webservice + formulario, un PLAN_MESHADA1 agregado queda con ambas fechas **Hecho (2026-12-17):** en plenitud-test, solicitud 382211, el plan 88 (PLAN_MESHADA1) del titular quedó con FECHA_ALTA = FECHA_HABILITACION = 17/12/2026; confirmado por el desarrollador.
