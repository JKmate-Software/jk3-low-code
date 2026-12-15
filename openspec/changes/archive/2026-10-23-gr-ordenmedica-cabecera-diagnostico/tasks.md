## 1. Dependencias

- [x] 1.1 Mostrar al desarrollador la tabla de la dependencia a linkear (`PROC_SET_INNOVAME_TO_DIAG`, webservice 111741832, que usa `btn_seleccionarDiagnostico`) y, con su confirmación explícita, ejecutar `linkear_webservice_formulario` sobre 1000010195. Verificar con `listar_webservices_del_formulario`.

## 2. Controles, eventos y JS de la cabecera

- [x] 2.1 `crear_control` en `CONTROL_FORM_11208982`:
  - INPUT SEARCH (tipo 34) "Diagnóstico", `col-md-4`, `ID` `search_diag`;
  - TEXTAREA (tipo 5) "Indicaciones", `col-md-12`, `ID` `INDICACIONES`, `LONGITUD` 200;
  - INPUT CHECK (tipo 2) "Confidencial", `col-md-4`, `ID` `CONFIDENCIAL`.
- [x] 2.2 Ajustar el orden con `modificar_control` + `ORDEN` (no `mover_control`): `search_diag` 6, `INDICACIONES` 7, `divObservaciones` (11208985) 8, `CONFIDENCIAL` 9, botón (11208983) 10. Releer en `PROCESOS_SISTEMAS_CONTROLES` (última versión, activos) y, si la tool corrió algún hermano, fijarlo explícitamente hasta que quede: `COD_ORDEN_MEDICA`, `COD_TIPO_ORDEN_MEDICA`, `cbo_matricula`, `NRO_AFILIADO`, `search_os`, `search_diag`, `INDICACIONES`, `divObservaciones`, `CONFIDENCIAL`, botón.
- [x] 2.3 `crear_control` en la raíz (`contenedorPadreId` 0) de un HTMLBOX (tipo 29), `col-md-1`, con `TEXTO` = el `TEXTO` del control 11258121 del Recetario. Verificar en `PROCESOS_SISTEMAS_CONTROLES` (última versión) que `CHAR_LENGTH` y `HASH` del `TEXTO` sin blancos (espacio, CR, LF, TAB) son iguales a los del 11258121 (hoy 4.495 caracteres). Si difieren, ubicar la diferencia por tramos y corregir con `modificar_control`.
- [x] 2.4 `crear_evento_control` sobre `search_diag`:
  - `ClickBuscar` (3000): `$("#dxQueryField").val($("#search_diag").val()); runDxLookup(); dxModalController.show();`
  - `ClickLimpiar` (3005): `$("#search_diag").val(""); _COD_DIAGNOSTICO = null; _DIAGNOSTICO = null;`
- [x] 2.5 Editar `eventos/1000010195-FORM_SCRIPTS.js` con Edit (sin append) y releerlo en frío contra una copia del original, para confirmar que solo hay agregados y los cambios descritos:
  - agregar `var _COD_DIAGNOSTICO = null;`, `var _DIAGNOSTICO = null;` y `function btn_seleccionarDiagnostico(obj)` copiada del Recetario (líneas 1339–1362). Sumarle `_DIAGNOSTICO = obj.descdiagnostico ? obj.descdiagnostico.substring(0, 200) : null;` y, en respuesta vacía, `BSAlert("No se pudo registrar el diagnóstico seleccionado")`;
  - en `insertarOrdenMedica()`: después de las validaciones existentes, validar `_COD_DIAGNOSTICO`, `INDICACIONES` y `OBSERVACIONES` con `BSAlert` + `return`. Reemplazar `OBSERVACIONES: obs` por el valor de `#OBSERVACIONES` y agregar `DIAGNOSTICO: _DIAGNOSTICO`, `COD_DIAGNOSTICO: _COD_DIAGNOSTICO`, `INDICACIONES` y `CONFIDENCIAL: $("#CONFIDENCIAL").is(":checked") ? 1 : 0`;
  - en `getOrdenMedica()`: `$("#search_diag").val(orden.DIAGNOSTICO)`, `_DIAGNOSTICO = orden.DIAGNOSTICO`, `_COD_DIAGNOSTICO = orden.COD_DIAGNOSTICO`, `$("#INDICACIONES").val(orden.INDICACIONES)` y `$("#CONFIDENCIAL").prop("checked", orden.CONFIDENCIAL == 1)`. `OBSERVACIONES` ya se carga.
- [x] 2.6 `compilar_y_previsualizar` del formulario 1000010195 y esperar `exitoso: true`. Con lectura fresca, verificar:
  - en `form.json`: los 3 controles con su tipo, `RESPONSIVE`, `LONGITUD`, eventos y orden; el HTMLBOX en la raíz;
  - en `form.html`: `search_diag`, `<textarea id="INDICACIONES" ... maxlength="200">`, el checkbox `CONFIDENCIAL`, y `dxLookupModal`, `dxQueryField` y `FuncionExterna('innovamedDiagnostico'` una sola vez;
  - que no se repita ningún `ID` entre cabecera y detalle.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): `ordenmedica` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico. No hay spec que escribir. Correr `npm test -- -g "ordenmedica"` desde la raíz del repo y registrar el resultado real. **Resultado (2026-10-23):** falla por el `iframe-global` del shell (intercepta el click en `COD_TIPO_ORDEN_MEDICA`); el desarrollador dio la task por cerrada con la verificación manual (3.2). En AREVALO el smoke está bloqueado hoy por el `iframe-global` del shell (ver changes anteriores de Orden Médica).
- [x] 3.2 Verificación manual (`innovamedDiagnostico` es una API externa con datos reales):
  - buscar un diagnóstico y elegirlo;
  - limpiar y generar: avisa que falta el diagnóstico;
  - completar todo menos indicaciones y después menos observaciones: cada aviso;
  - generar sin tildar confidencial y otra con confidencial tildado: comprobar con `firebird-lectura` que quedaron `DIAGNOSTICO`, `COD_DIAGNOSTICO`, `INDICACIONES`, `OBSERVACIONES` y `CONFIDENCIAL` 0/1;
  - reabrir cada orden: se ven todos los datos y el tilde.

  Requiere confirmación del desarrollador (captura o descripción de lo visto).
