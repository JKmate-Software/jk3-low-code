## 1. Preparación

- [x] 1.1 Leer `JK3-ADA/Forms/1002011632-crm_plan_de_prevision_costo/AGENTS.md` y confirmar que el formulario está tomado por el desarrollador en esta instancia (sin tomar, la escritura del `.js` no llega a la BD); verificar con `PROCESOS_SISTEMAS.COD_DESARROLLADOR` de 1002011632 no nulo.
- [x] 1.2 Extraer el estado actual de `PROC_CREAR_PRE_CONTRAT_DESC_MOV` con `extract_ddl` (`jk3-DESARROLLO`) a `db-scripts/crm_plan_de_prevision_costo/rollback/proc-crear-pre-contrat-desc-mov-rollback.sql`, envuelto en `SET TERM`; verificar que el archivo existe y que su firma coincide con la del script de `pendientes/` (mismos 25 parámetros y 4 salidas).

## 2. Base de datos (DESARROLLO)

- [x] 2.1 Crear `PROC_LIST_PROPUESTAS_LIB_CRM` con `db-scripts/crm_plan_de_prevision_costo/pendientes/proc-list-propuestas-lib-crm.sql`; verificar con `SELECT * FROM PROC_LIST_PROPUESTAS_LIB_CRM(NULL, NULL)` que devuelve filas, que ningún `COD_PROPUESTA` se repite y que ninguna propuesta listada tiene más de una `CONFIG_CUOTAS_PERIODICAS` con `FECHA_BAJA` nula.
- [x] 2.2 Verificar los filtros de 2.1: `PROC_LIST_PROPUESTAS_LIB_CRM('<legajo de una fila>', NULL)` devuelve esa propuesta, y una propuesta con dos cuotas activas o sin cuota activa no aparece aunque se filtre por su legajo.
- [x] 2.3 Aplicar la nueva versión de `PROC_CREAR_PRE_CONTRAT_DESC_MOV` con `db-scripts/crm_plan_de_prevision_costo/pendientes/proc-crear-pre-contrat-desc-mov.sql` (requiere 1.2); verificar en `RDB$PROCEDURE_PARAMETERS` que la firma no cambió y que el fuente contiene `COD_PROPUESTA_RELACIONADA` y `COD_CONFIG_CUOTA_PER_REL` en las dos llamadas a `PROC_SET_PRE_CONTRATOS_ART`.
- [x] 2.4 Cargar los datos de prueba `db-scripts/crm_plan_de_prevision_costo/datos-prueba/liberador-mantencion.sql` (tipo 21 liberador, `EDOBAJALIB` = 92); verificar con `SELECT` que `TIPOS_CONTRATOS` 21 tiene `ES_LIBERADOR_MANTENCION = 1` y que existe la macro `EDOBAJALIB`.

## 3. Webservice y browser

- [x] 3.1 Con el webservice `ws_crm_obterner_datos_del_plan` (COD 10020547) tomado por el desarrollador en el IDE, cambiar su SSQL con `modificar_webservice` al de design.md (Decisión 1); verificar con `consultar_webservice_por_nombre` el SSQL nuevo y que `consultar_parametros_webservice` sigue mostrando solo `PLAN_ID`.
- [x] 3.2 Crear el browser `BROW_PROC_LIST_PROPUESTAS_LIB_CRM` con `crear_browser` (SSQL `SELECT * FROM PROC_LIST_PROPUESTAS_LIB_CRM(@P_LEGAJO, @P_NRO_DOCUMENTO)`, título "Propuestas a liberar de mantención", categoría `JKMTWEB3`), sus parámetros de entrada `P_LEGAJO` (VarChar 20) y `P_NRO_DOCUMENTO` (VarChar 35) con `agregar_parametro_entrada_browser`, y sus columnas de salida con `agregar_columna_salida_browser`: visibles `PROPUESTA`, `PARCELA`, `CLIENTE`, `NRO_DOCUMENTO`, `CATEGORIA_CUOTA`, `IMPORTE_CUOTA`; ocultas `COD_PROPUESTA`, `COD_CLIENTE`, `COD_CONFIGURACION`, `FECHA_INICIO_CUOTA`. Verificar con `consultar_browser_por_nombre`.
- [x] 3.3 Linkear el browser al formulario 1002011632 con `linkear_browser_formulario`; verificar que aparece en `listar_browsers_del_formulario` y en `dependencias/dependencias.json` (`browsers`).

## 4. Formulario `crm_plan_de_prevision_costo`

- [x] 4.1 Editar `eventos/1002011632-FORM_SCRIPTS.js` (evento existente, código completo, sin append por shell) según design.md, Decisión 3: variables `es_liberador` y `cod_propuesta_liberador`; función `cargarDatosLiberador()` llamada desde el callback de `cargarPlanDePrevision()` (llama `ws_crm_obterner_datos_del_plan` con `PLAN_ID: ID_INTER`, valida que el array no esté vacío y, si `ES_LIBERADOR_MANTENCION == 1`, pone `es_liberador = true` y muestra `#divPltPropuesta`); `abrirBuscadorPropuestas()` deriva a `abrirBuscadorPropuestasLiberador(legajo, documento)` cuando `es_liberador` (parámetros `undefined` si están vacíos; al elegir: `cod_propuesta_liberador = resultado.COD_PROPUESTA`, completa `#txt_nro_propuesta`, `#txt_legajo_parcela`, `#txt_propuesta_cliente`, limpia `#filtro_propuesta` y `#filtro_documento`, cierra la modal); en `#siguiente`, antes de `validarFechaPrimeraCuota()`, `BSAlert` + `return` si `es_liberador` y `cod_propuesta_liberador == ""`; en `crearPreContrato()`, `data.COD_PROPUESTA` toma `cod_propuesta_ampliacion` o, si está vacío, `cod_propuesta_liberador`. La rama de ampliación queda igual. Verificar releyendo el archivo en frío contra el original que no se perdió código (en particular `abrirBuscadorPropuestas`, `crearPreContrato` y `cargarPlanDePrevision`).
- [x] 4.2 `compilar_y_previsualizar` del formulario 1002011632 y esperar `exitoso: true`; verificar en frío en `form.json`/`form.html` que siguen `modalBuscadorPropuesta`, `btnBuscarPropuesta`, `filtro_propuesta`, `filtro_documento` y `#divPltPropuesta` (`form.html:208`).

## 5. Verificación funcional (DESARROLLO)

- [x] 5.1 Abrir el formulario con `ID_INTER=8` (plan liberador por 2.4): `#divPltPropuesta` visible; "Elegir propuesta" abre la modal; "Buscar" abre `BROW_PROC_LIST_PROPUESTAS_LIB_CRM` y al elegir una fila se completan propuesta, parcela y cliente.
- [x] 5.2 Con `ID_INTER=8` y sin propuesta elegida, `#siguiente` muestra el aviso y no guarda la sesión `datosPreContrato`; con propuesta elegida, avanza y la sesión tiene `COD_PROPUESTA`.
- [x] 5.3 Ejecutar `PROC_CREAR_PRE_CONTRAT_DESC_MOV` con el plan 8 y una propuesta de 2.1: `RESULTADO = 1` y todas las filas de `PRE_CONTRATOS_ARTICULOS` del precontrato tienen `COD_PROPUESTA_RELACIONADA` y `COD_CONFIG_CUOTA_PER_REL`; con una propuesta con dos cuotas activas o ninguna: `RESULTADO = 0`, `MENSAJE` informado y sin cambios en `PRE_CONTRATOS`.
- [x] 5.4 Con un plan no liberador (p. ej. tipo 50) y con el plan de ampliación (`ES_AMPLIACION = 1`, plan 42): `#divPltPropuesta` se comporta como antes, la ampliación sigue usando `browserBuscadorPropuestasCRM` y el precontrato deja `COD_PROPUESTA_RELACIONADA` y `COD_CONFIG_CUOTA_PER_REL` nulos.
- [x] 5.5 Aprobar el precontrato de 5.3 con `Grabar_Propuesta` (`PROC_GRABAR_PROPUESTA`): el contrato nuevo tiene `COD_PROPUESTA` = la propuesta elegida y `COD_CONFIGURACION_RELA` = la cuota; esa `CONFIG_CUOTAS_PERIODICAS` queda con `FECHA_BAJA` y `COD_ESTADO_DEUDA = 92`; no se crea otra cuota periódica para la propuesta. Hacerlo sobre un precontrato de prueba descartable.
- [x] 5.6 Revertir los datos de prueba (comentario "Revertir" de `datos-prueba/liberador-mantencion.sql`) cuando el desarrollador lo indique. Hecho 2026-11-06: tipo 21 destildado desde `abm/tipos_contratos` (`ES_LIBERADOR_MANTENCION = 0`, equivalente a NULL); la macro `EDOBAJALIB` (92) se conserva en DESARROLLO por decisión del desarrollador.

## 6. Testing

- [x] 6.1 ~~**Testing automatizado (Playwright)**: `crm_plan_de_prevision_costo` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico (`playwright/specs/_smoke.spec.js`), sin spec nuevo. Correr `npm test -- -g "crm_plan_de_prevision_costo"` con el toolchain externo (nunca `npm install` en el repo) y verificar que pasa. Es solo smoke: no avala el circuito liberador.~~ Anulada por el desarrollador (2026-11-06): no hace falta.
- [x] 6.2 ~~**Testing con Claude in Chrome** (complemento): ejercitar 5.1 y 5.2 contra DESARROLLO (abrir con `ID_INTER=8`, buscar, elegir, intentar "Siguiente" sin propuesta) y registrar lo observado.~~ Anulada por el desarrollador (2026-11-06): no hace falta.
- [x] 6.3 **Verificación manual**: el desarrollador confirma, con captura o descripción explícita, que la baja de 5.5 se ve correcta en la consulta de cuotas periódicas de la propuesta. En Valles Unidos, antes del despliegue, correr `docs/explorations/crm-liberador-mantencion-EDOBAJALIB-valles-unidos-test.sql` y comparar `PROC_CREAR_PRE_CONTRAT_DESC_MOV` de esa base con la de DESARROLLO.

## 7. Formulario `tipos_contratos`

- [x] 7.1 Con el formulario 1002011687 tomado, `crear_control`: tipo 2 (CHECKBOX), `CAMPO` `ES_LIBERADOR_MANTENCION`, título "Libera Mantención", padre `CONTROL_FORM_100203312`, `RESPONSIVE` `col-md-4`, ubicado después de `CONTROL_FORM_1117412006` ("Es Alquiler"; usar `mover_control` si hace falta).
- [x] 7.2 `compilar_y_previsualizar` y esperar `exitoso: true`; verificar en frío en `form.json`/`form.html` el control nuevo con su `CAMPO` y que los checks vecinos siguen igual.
- [x] 7.3 En DESARROLLO, abrir el tipo 21: el check aparece tildado (dato de prueba 2.4). Destildarlo y grabar debe dejar 0; volver a tildarlo y grabar debe dejar 1, verificado con `SELECT`.
