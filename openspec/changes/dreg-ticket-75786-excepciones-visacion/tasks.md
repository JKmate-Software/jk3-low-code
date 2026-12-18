# Tasks

Scripts en `db-scripts/FichaVisaciones/pendientes/` (respaldos en `rollback/`). Destino: **promed-test**, lo
aplica el desarrollador a mano; el agente no ejecuta nada ahí. `jkmate-apply` pide el ok del grupo antes
de seguir.

## 1. Base de datos (promed-test)

- [x] 1.1 Respaldos de lo que existe hoy en `rollback/`: `02-proc-insertar-visaciones-jk3-rollback.sql` (cuerpo vigente de promed-test) y
  `01-alter-visaciones-es-excepcion-rollback.sql` (`DROP` de la columna). Verificar que cada archivo existe
  y que el cuerpo de cada respaldo es el de la versión de promed-test.
- [x] 1.2 `pendientes/01-alter-visaciones-es-excepcion.sql`: `ALTER TABLE VISACIONES ADD ES_EXCEPCION SMALLINT
  DEFAULT 0`. Verificar con `describe-table` de `VISACIONES` (promed-test) que la columna existe.
- [ ] 1.3 `pendientes/02-proc-insertar-visaciones-jk3.sql`: parámetro `ES_EXCEPCION` al final con `DEFAULT 0`,
  validación de `OBS_INTERNA` antes de crear el comprobante y guardado de `ES_EXCEPCION`. Verificar con
  `describe-procedure` que el SP tiene 43 parámetros de entrada (42 + 1) y que `validBlr` es `true`; comparar
  el cuerpo nuevo contra `rollback/02-...` y confirmar que solo difieren el parámetro, la validación y la
  columna del `INSERT`.
- [x] 1.4 (Quitada del change: `PROC_INSERTAR_VISACIONES` solo se llama desde `guardarVisacionFinal_bk`, código muerto, y lo comparten otros formularios.)
- [x] 1.5 `pendientes/04-proc-get-cant-excepc-visacion.sql`. Verificar con datos reales de promed-test: un
  cliente con excepciones devuelve cantidad y última fecha; uno sin excepciones, cantidad 0 y fecha nula; una
  visación marcada con comprobante anulado no se cuenta.
- [x] 1.6 `pendientes/05-proc-list-excepciones-visacion.sql`. Verificar: devuelve código de visación, fecha,
  prestador, artículo y observación interna, sin anuladas, de la más nueva a la más vieja; para un cliente sin
  excepciones no devuelve filas.
- [ ] 1.7 Prueba de la regla en la base: `PROC_INSERTAR_VISACIONES_JK3` con `ES_EXCEPCION = 1` y `OBS_INTERNA`
  vacía devuelve `RESULTADO = -1` y no crea comprobante ni visación; con `ES_EXCEPCION` omitido o nulo se
  comporta como antes. Verificar por conteo de `VISACIONES`/`COMPROBANTES` antes y después.

## 2. Webservices

- [x] 2.1 `crear_webservice_desde_procedure` para `PROC_GET_CANT_EXCEPC_VISACION` y
  `PROC_LIST_EXCEPCIONES_VISACION` (con el formulario `1120810233` como destino del linkeo). Verificar con
  `listar_webservices_del_formulario` que ambos aparecen y con `consultar_parametros_webservice` que
  `P_COD_CLIENTE` está registrado con ese nombre exacto.
- [x] 2.2 Agregar `@ES_EXCEPCION` (al final) al webservice `PROC_INSERTAR_VISACIONES_JK3`
  (`agregar_parametro_webservice` / `modificar_webservice`, tomándolo antes en el VCS si hace falta). Verificar con `consultar_webservice_por_nombre` que el `SSQL` y el parámetro quedaron, y
  que los demás parámetros no cambiaron.
- [x] 2.3 Mostrar al desarrollador la tabla de los webservices de inserción que el formulario usa y que no
  están en `dependencias/dependencias.json` y, con su ok explícito, linkearlos. Verificar releyendo
  `dependencias.json`.

## 3. Formulario `1120810233-FichaVisaciones`

- [x] 3.1 Con `crear_control`: `chkExcepcionOrdenIncompleta` (INPUT CHECK, título "Excepción por orden
  incompleta", `col-md-4`), `lblExcepcionesInfo` (STATIC, `col-md-5`) y `btnExcepcionesDetalle` (BUTTON,
  "Ver detalle", `col-md-3`), todos con padre `112081175` y ORDEN 15, 16 y 17 (después de `txtObsInterna`).
  Verificar en `form.json` y `form.html` (tras `compilar_y_previsualizar`) los tres `ID`, el orden y que la
  suma de columnas de la fila es 12.
- [x] 3.2 `MODAL_EXCEPCIONES` (MODAL, siguiendo el patrón de `MODAL_CC` / `MODAL_AMBULANCIA`) con la SELGRID
  `GRILLAEXCEPCIONES` y sus columnas: código de visación, fecha, prestador, artículo, observación interna
  (`agregar_columna_grilla`; fecha con `ONPINTARCELDA` según EVT-03). Verificar columnas y evento en
  `form.json`.
- [ ] 3.3 En `eventos/1120810233-FORM_SCRIPTS.js`: función `actualizarResumenExcepciones()` que llama a
  `PROC_GET_CANT_EXCEPC_VISACION` con `#_CodCliente`, escribe "Excepciones: n | Última: DD/MM/AAAA" (fecha
  vacía si no hay) y avisa con `BSAlert` ante error; engancharla al final de `cargarPaciente` y dejar el
  resumen en 0/vacío en `limpiarPaciente`. Verificar en la vista previa: cargar un beneficiario con y sin
  excepciones y limpiar.
- [ ] 3.4 `crear_evento_control` de `click` para `btnExcepcionesDetalle` (comprobar que el tipo de evento
  figura en `relaciones_controles` de `skills/esquema-eventos.json` para BUTTON): llama a
  `PROC_LIST_EXCEPCIONES_VISACION`, llena `GRILLAEXCEPCIONES` con `FuncionesGrillas.llenarGrilla` y abre el
  modal. Verificar con un beneficiario con excepciones (filas) y sin ellas (modal vacío, sin error).
- [ ] 3.5 Guardado: en el armado de `parametroVisa` de `guardarVisacionFinal` (~línea 3413) agregar `ES_EXCEPCION` (1/0
  según el check) y, antes de guardar, validar que con el check tildado
  `txtObsInterna` no esté vacía (`BSAlert` y sin llamar a ningún webservice). Verificar: guardar con check y
  sin observación muestra el aviso y no crea visación; con observación guarda y `VISACIONES.ES_EXCEPCION = 1`.
- [ ] 3.6 En `limpiarProveedores()` destildar `chkExcepcionOrdenIncompleta` junto con `txtObsInterna`.
  Verificar: tras guardar o limpiar, el check queda destildado.
- [ ] 3.7 `compilar_y_previsualizar` (`exitoso: true`) y revisión fresca de `form.json`/`form.html`; captura de
  la vista previa para comprobar que el check, la línea de excepciones y el botón quedan en una sola fila bajo
  las observaciones y que "Datos de Artículo" no se desplazó.

## 4. Integración

- [ ] 4.1 Con promed-test: visar con excepción (con observación interna), verificar `ES_EXCEPCION = 1`, que el
  resumen del beneficiario sube en 1 y que el detalle muestra la visación; anular esa visación y verificar que
  deja de contarse.
- [ ] 4.2 Regresión de los consumidores del SP de inserción: guardar una visación desde
  `FichaDePresupuestoDeCoberturaInt`/`Ext` (y `portal_prestadores`, si hay forma de probarlo) y verificar que
  se guarda igual que antes, con `ES_EXCEPCION = 0`.
- [ ] 4.3 Confirmar con Blas Garay si `VISACIONES.COD_CLIENTE` es el titular o el beneficiario y, si no es el
  beneficiario, ajustar qué código se manda como `P_COD_CLIENTE`.

## Workflow follow-up

- Enviar el formulario al VCS (`jkmate-form-checkout`) cuando el desarrollador lo apruebe, y archivar con
  `jkmate-archive`.
