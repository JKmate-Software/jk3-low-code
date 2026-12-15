# Tasks

Formulario: `JK3-ADA/Forms/111161007-generacion_servicios_sociales/`. Leer su `AGENTS.md` antes de empezar. Scripts de base en `db-scripts/generacion_servicios_sociales/`. Se aplican solo en DESARROLLO, con confirmación explícita vía `jkmate-apply`.

## 1. Sincronizar DESARROLLO con futuro-prod

- [x] 1.1 Antes de cualquier script destructivo, extraer con `extract_ddl` de `jk3-*` la versión actual en DESARROLLO de cuatro SPs y guardarla en `rollback/`:

  | SP | Archivo de rollback |
  |---|---|
  | `PROC_UPDATE_CONFIG_CUO_PER_CLI` | `pg-gssf-03-proc-update-config-cuo-per-cli-rollback.sql` |
  | `JKMT_EVAL_CONFIG` | `pg-gssf-04-jkmt-eval-config-rollback.sql` |
  | `PROC_GET_CONFIG_CUOTA_PER_CLI` | `pg-gssf-05-proc-get-config-cuota-per-cli-rollback.sql` |
  | `PROC_GUARDAR_TMP_CONF_TEMP` | `pg-gssf-08-proc-guardar-tmp-conf-temp-rollback.sql` |

  Verificación: existen los 4 archivos con `CREATE OR ALTER PROCEDURE` completo.
- [x] 1.2 Script `pendientes/pg-gssf-01-alter-config-cuotas-per-temp-cod-usuario-logueado.sql` (columna `CONFIG_CUOTAS_PER_TEMP.COD_USUARIO_LOGUEADO`). Verificación: `RDB$RELATION_FIELDS` la muestra.
- [x] 1.3 Script `pendientes/pg-gssf-02-sp-proc-set-us-log-confcuoper-temp.sql`. Después, `crear_webservice_desde_procedure` de `PROC_SET_US_LOG_CONFCUOPER_TEMP`, linkeado a 111161007. Verificación: `consultar_webservice_por_nombre` lo devuelve con `@PCOD_CONFIGURACION` y `@PCOD_USUARIO_LOGUEADO`.
- [x] 1.4 Script `pendientes/pg-gssf-03-sp-proc-update-config-cuo-per-cli-sync-prod.sql`. Verificación:
  - `RDB$PROCEDURE_PARAMETERS` muestra 19 parámetros de entrada.
  - `consultar_parametros_webservice` del webservice `PROC_UPDATE_CONFIG_CUO_PER_CLI` coincide con los 19 parámetros. Si falta alguno, `agregar_parametro_webservice`.
- [x] 1.5 Script `pendientes/pg-gssf-04-sp-jkmt-eval-config-sync-prod.sql`. Verificación: el hash del source coincide con futuro-prod, salvo por la codificación de 'años'.
- [x] 1.6 Script `pendientes/pg-gssf-05-sp-proc-get-config-cuota-per-cli-sync-prod.sql`. Verificación: devuelve `EDAD`, `TIPO_DESCUENTO`, `DESCUENTO` y `MOTIVO_SALIDA` para una afiliación de prueba.
- [x] 1.8 Script `pendientes/pg-gssf-09-sp-proc-get-estados-de-deuda-acti-sync-prod.sql`, con rollback previo en `rollback/`. Es una diferencia detectada en la prueba: en DESARROLLO, con `ACTIVA_ENTRA` NULL no devuelve estados, el combo Estado de "Modificar Solicitud" queda vacío y aparece "Debe seleccionar un estado deuda". Verificación: `SELECT * FROM PROC_GET_ESTADOS_DE_DEUDA_ACTI(NULL)` devuelve todos los estados.
- [x] 1.7 (Probado en futuro-test el 2026-11-23: DESARROLLO tiene PROC_NUEVA_SOLICITUD y otros SPs atrasados respecto de prod.) Smoke del circuito sin cambios de JS, en DESARROLLO: editar un integrante (`PROC_UPDATE_CONFIG_CUO_PER_CLI`), presionar Actualizar y Generar Certificado sobre una afiliación existente. Verificación: no hay errores de webservice y `CONFIG_CUOTAS_PER_TEMP.COD_USUARIO_LOGUEADO` queda con el usuario.

## 2. Fecha de habilitación manual (todos los clientes)

- [x] 2.1 Script `pendientes/pg-gssf-06-alter-config-cuota-per-cli-temp-fecha-hab-manual.sql`. Verificación: la columna existe con `DEFAULT 0 NOT NULL` y las filas existentes quedan en 0.
- [x] 2.2 Script `pendientes/pg-gssf-07-sp-proc-set-fecha-hab-manual-temp.sql`. Después, `crear_webservice_desde_procedure` de `PROC_SET_FECHA_HAB_MANUAL_TEMP`, linkeado a 111161007. Verificación: con una fila inexistente devuelve `RESULTADO = 0`; con una existente devuelve 1 y deja `FECHA_HAB_MANUAL = 1`.
- [x] 2.3 Script `pendientes/pg-gssf-08-sp-proc-guardar-tmp-conf-temp-fecha-hab-manual.sql` (design D4). Verificación:
  - Con una fila marcada y un plan con `COD_EXPRESION_HABILITACION`, `SELECT * FROM JKMT_EVAL_CONFIG(<cod>)` no cambia su `FECHA_HABILITACION`.
  - Sin la marca, la fecha se recalcula como antes.
- [x] 2.4 En `eventos/111161007-FORM_SCRIPTS.js`, implementar D3. Verificación: una relectura en frío del `.js` muestra el código completo, sin pérdidas respecto del original.
  - Guardar el valor inicial de `ucFechaFechaHabilitacion` en `LimpiarModalAdd()` y `EditarFilaAfiliado()`.
  - En `AgregarIntegrante()`, si la fecha cambió, llamar a `PROC_SET_FECHA_HAB_MANUAL_TEMP` con `P_COD_CLIENTE`, `P_COD_CONFIGURACION` y `P_ORDEN`, después de `PROC_SET_CONFIG_CUOTA_PER_CLI` o `PROC_UPDATE_CONFIG_CUO_PER_CLI`.
  - Si la llamada no responde o devuelve `RESULTADO != 1`, mostrar un `BSAlert`.

## 3. Formulario: importe, códigos ocultos y botones

- [x] 3.1 Con `PRJ_FUTURO`, dejar `txtImporte` habilitado (design D7) en tres lugares. Verificación: en Futuro el campo se edita con Precio fijo destildado; en otros clientes, el comportamiento sigue igual.
  - `CargarDatosSistemaActual()` y `EditarFilaAfiliado()` de `FORM_SCRIPTS`.
  - `eventos/111161007-111121729-CHKPRECIOFIJO_CHANGE.js`: no deshabilitar el campo cuando el check se destilda.
- [x] 3.2 Revisar en `form.html` qué id tiene el contenedor del HTMLBOX `CONTROL_FORM_111121513`. Después, en `eventos/111161007-FORM_ONLOAD.js`, ocultarlo con `existePrecompilador("PRJ_FUTURO")`. Verificación: en Futuro no se ve, y buscar una afiliación sigue cargando `txtCodConfiguracion`.
- [x] 3.3 `mover_control` de `CONTROL_FORM_111122476`, `CONTROL_FORM_111122477` y `CONTROL_FORM_111121730` antes de `GRILLAINTEGRANTES` dentro de `CONTROL_FORM_111122486`, con el orden de design D8.
- [x] 3.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío en `form.json`/`form.html` el `ORDEN` de los 3 botones y de `GRILLAINTEGRANTES`, buscando cada id puntual.

## 4. Registro de modificaciones y totales (PRJ_FUTURO)

- [x] 4.1 Leer `CargarDtsContrato()` y confirmar de qué campo sale el `COD_CLIENTE` titular en `EDICION`. Si no hay un campo directo, se toma la fila titular de `GRILLAINTEGRANTES`. Anotar la decisión en design D5.
- [x] 4.2 Crear `registrarModificacionFuturo(codConfiguracion, esRenovacion)` en `FORM_SCRIPTS` según design D5 (`PROC_AGREGAR_MENSAJE_JK3_FUT`, `COD_CATEGORIA_MENSAJE` 0, sin parámetros `null` explícitos). Llamarla en `GenerarCertificado()` junto a `registrarModificacion()`, solo con `EDICION` y `PRJ_FUTURO`. Verificación: después de generar sobre una afiliación existente aparece la fila en `MENSAJES_CLIENTES`, con categoría 0, el usuario y el `COD_CONFIGURACION`, y se ve en la solapa Observaciones del cliente.
- [x] 4.3 `linkear_webservice_formulario` de `PROC_AGREGAR_MENSAJE_JK3_FUT` (11250103) a 111161007, si no está linkeado. Declararlo en `dependencias/dependencias.json` junto con `PROC_SET_US_LOG_CONFCUOPER_TEMP` y `PROC_SET_FECHA_HAB_MANUAL_TEMP`. Verificación: `listar_webservices_del_formulario` los muestra.
- [x] 4.4 Con `PRJ_FUTURO`, llamar a `ActualizarRegistroSolicitud()` en dos lugares (design D6). Verificación: en Futuro los totales cambian sin presionar Actualizar y el `BSAlert` de validación aparece cuando corresponde.
  - En `AgregarIntegrante()`, después de `CargarGrillaIntegrantes()` y de la marca de la task 2.4.
  - En el callback de éxito de `PROC_BORRAR_CONFIG_CLI`, dentro de `BorrarConfigCliente()`.
  - Ajuste de la prueba: en Futuro, `recalcularTotalesFuturo()` reemplaza la recarga directa de la grilla (dos `llenarGrillaConPost` seguidos daban `b.nTableWrapper is null`), y el handler `draw` de `CargarGrillaIntegrantes()` se registra una sola vez y tolera `FECHA_SALIDA` null.

## 5. Integración

- [x] 5.1 Releer en frío los `.js` editados contra sus originales (FORM_SCRIPTS, FORM_ONLOAD y CHKPRECIOFIJO_CHANGE) y `compilar_y_previsualizar` final, con `exitoso: true`.
- [x] 5.2 (No aplicable: el smoke falla por `google is not defined`, ajeno al formulario; confirmado por el desarrollador el 2026-11-23.) Testing automatizado (Playwright): 111161007 ya está en `playwright/formularios.json`, así que el smoke genérico lo cubre y no hay spec nuevo. Comando: `npm test -- -g "generacion_servicios_sociales"`.
- [x] 5.3 (Reemplazada por la prueba manual del desarrollador en futuro-test: DESARROLLO no abre Modificar Solicitud por SPs atrasados.) Testing con Claude in Chrome, en DESARROLLO con `PRJ_FUTURO`: alta y edición de integrantes con importe editado sin Precio fijo, borrado de integrante (totales automáticos) y Generar Certificado sobre una afiliación existente (mensaje SISTEMA). Detallar qué se ejercitó.
- [x] 5.4 Verificación manual de la fecha de habilitación. Requiere confirmación del desarrollador, con captura o descripción de lo visto:
  - alta con ingreso de hoy y un plan con regla de habilitación;
  - cambio de la fecha, Actualizar y Generar Certificado;
  - `CONFIG_CUOTA_PER_CLIENTES.FECHA_HABILITACION` tiene que quedar con la fecha cargada.

  Si otro paso de `GenerarCertificado()` la pisa (riesgo de design), pausar y consultar.
- [x] 5.5 Verificación manual de layout: los botones quedan arriba de la grilla en Futuro y en otro precompilador, y los códigos están ocultos solo en Futuro. Requiere confirmación del desarrollador.

## Workflow follow-up

- Archivar con `jkmate-archive`. Al archivar, subir a futuro-prod por el circuito de migraciones solo lo que no existe allí: la columna `FECHA_HAB_MANUAL`, `PROC_SET_FECHA_HAB_MANUAL_TEMP` y `PROC_GUARDAR_TMP_CONF_TEMP`. Los scripts 01 a 05 ya están en prod.
