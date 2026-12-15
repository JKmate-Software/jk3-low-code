## 1. Base de datos (DESARROLLO)

- [x] 1.1 Respaldar `LLENAR_TABLA_TEMP_VAR_SS_JK3` con `extract_ddl` de `jk3-DESARROLLO` en
  `db-scripts/actualizacionImporteSolicitudesPlanes/rollback/02-llenar_tabla_temp_var_ss_jk3-rollback.sql`.
  Verificación: el archivo tiene el `CREATE OR ALTER` completo con los 14 parámetros y las cuatro ramas de carga.
- [x] 1.2 Crear `PROC_GET_TIPOS_VENC_ACT_IMP` con
  `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/01-proc_get_tipos_venc_act_imp.sql`. Verificación:
  `RDB$VALID_BLR = 1` y `SELECT * FROM PROC_GET_TIPOS_VENC_ACT_IMP` devuelve primero `-14` "Vencimientos 1 y 4"
  (DESARROLLO tiene `PRJ_PLENITUD`) y después los 3 tipos de `TIPOS_VENCIMIENTOS`.
- [x] 1.3 Modificar `LLENAR_TABLA_TEMP_VAR_SS_JK3` con
  `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/02-llenar_tabla_temp_var_ss_jk3.sql` (parte del fuente
  de plenitud-test). Verificación: `RDB$VALID_BLR = 1`, misma lista de parámetros en `RDB$PROCEDURE_PARAMETERS`
  y el fuente contiene `VENC_1_Y_4` en las cuatro ramas.
- [x] 1.4 Respaldar `PROC_GET_TIPOS_VENC_ACT_IMP` con `extract_ddl` de `jk3-DESARROLLO` en
  `db-scripts/actualizacionImporteSolicitudesPlanes/rollback/03-proc_get_tipos_venc_act_imp-largos-rollback.sql`.
  Verificación: el archivo tiene el `CREATE OR ALTER` completo.
- [x] 1.5 Pasar las salidas de `PROC_GET_TIPOS_VENC_ACT_IMP` a largos fijos con
  `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/03-proc_get_tipos_venc_act_imp-largos.sql`
  (`DESCRIPCION VARCHAR(50)`, `TIPO_CONTRATO_SS VARCHAR(35)`; con `TYPE OF COLUMN` quedó `VARCHAR(15)` en
  plenitud-test y falló). Verificación: `RDB$VALID_BLR = 1`, `TIPO_CONTRATO_SS` con largo 35 en
  `RDB$PROCEDURE_PARAMETERS` y `SELECT * FROM PROC_GET_TIPOS_VENC_ACT_IMP` devuelve `-14` primero.

## 2. Formulario `abm/actualizacionImporteSolicitudesPlanes` (1115810223)

- [x] 2.1 Tomar el formulario con `jkmate-form-checkout` (hoy "SOLICITUD APROBADA") y leer su `AGENTS.md`.
  Verificación: la carpeta `JK3-ADA/Forms/1115810223-*` está montada.
- [x] 2.2 `crear_webservice_desde_procedure` con `PROC_GET_TIPOS_VENC_ACT_IMP`, linkeado al formulario.
  Verificación: `listar_webservices_del_formulario` lo muestra y `dependencias/dependencias.json` lo declara.
- [x] 2.3 `modificar_control` sobre `selectTiposVencimientos` (111749322) con los tres campos juntos:
  `DATASET = SELECT * FROM PROC_GET_TIPOS_VENC_ACT_IMP`, `CAMPO_CLAVE_DATASET = COD_TIPO_VENCIMIENTO`,
  `CAMPO_DESC_DATASET = DESCRIPCION`; el resto de las propiedades sin cambios (selección simple).
  Verificación: en la base, la última versión del control tiene los tres campos con esos valores.
- [x] 2.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html` buscando
  `selectTiposVencimientos`. Verificación: el dataset apunta a `PROC_GET_TIPOS_VENC_ACT_IMP` y no se perdieron
  `CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET`.
- [x] 2.5 Verificar en el navegador (DESARROLLO) que `selectTiposVencimientos` muestra "Vencimientos 1 y 4" como
  primera opción y que con un tipo puntual (p. ej. "prueba 1") `btnActualizarConFiltros` carga la grilla como antes.
  Resultado: el desarrollador lo dio por cubierto con la prueba equivalente en plenitud-test (orden de opciones
  confirmado; "Vencimiento 1" cargó 27 configuraciones, igual que antes del cambio).

## 3. Pruebas en plenitud-test (las hace el desarrollador)

- [x] 3.1 El desarrollador publica en plenitud-test, en este orden: scripts 01 y 02, webservice
  `PROC_GET_TIPOS_VENC_ACT_IMP` creado y linkeado, y el formulario. Verificación: confirmación del desarrollador;
  el agente comprueba con `firebird-clientes` (solo lectura) que los dos procedures existen con `RDB$VALID_BLR = 1`.
- [x] 3.2 Cantidades esperadas: el agente calcula con `SELECT` de solo lectura en plenitud-test, para un rango de
  configuraciones que elija el desarrollador, cuántas configuraciones activas cargan "Vencimiento 1", "Vencimiento 4"
  y la opción combinada (= suma de las dos). Verificación: el desarrollador corre `btnActualizarConFiltros` con cada
  opción y la cantidad en `GRILLA_DATOS_PLANES` coincide.
- [x] 3.3 El desarrollador prueba "Vencimientos 1 y 4" combinado con un plan (`selectPlanes`) y con
  `btnGrabarRenovacion` sobre un lote chico. Verificación: solo entran contratos de tipo 1 y 4, no entran
  configuraciones sin contrato, y la renovación termina con el mensaje de siempre.

## 4. Testing automatizado (Playwright)

- [x] 4.1 `abm/actualizacionImporteSolicitudesPlanes` ya está en `playwright/formularios.json` y tiene spec propio
  (`playwright/specs/actualizacionImporteSolicitudesPlanes.spec.js`); no hay spec nuevo que escribir. Correr
  `npm test -- -g "actualizacionImporteSolicitudesPlanes"` contra DESARROLLO. Verificación: el smoke pasa (abre el
  formulario y sus controles responden); no es aval funcional de la opción nueva.
  Resultado (2026-12-10): 9 pasaron, 2 fallaron por datos de prueba ajenos al change, aceptado por el desarrollador:
  "modal de Análisis" (la config 624522 quedó sin contrato) y "cambio de plan masivo" (la cadena
  `ACT_TODAS_VAR_SS_*` no terminó; `LLENAR_TABLA_TEMP_VAR_SS_JK3` respondió bien).

## 5. Verificación manual

- [x] 5.1 Orden de opciones en el select AJAX en plenitud-test: "Vencimientos 1 y 4" primera y luego los tipos por
  descripción. Verificación: captura o descripción explícita del desarrollador.
