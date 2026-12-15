## 1. Script de BD

- [x] 1.1 Verificar con `firebird-lectura` que `PROC_GET_ORDEN_MEDICA` sigue igual a `db-scripts/ordenmedica/aplicados/20261023-proc-get-orden-medica-matricula.sql` (13 salidas; comparar largo y checksum del cuerpo contra `RDB$PROCEDURE_SOURCE`) y extraer ese `CREATE OR ALTER` a `db-scripts/ordenmedica/rollback/proc-get-orden-medica-obra-social-rollback.sql`.
- [x] 1.2 Aplicar `db-scripts/ordenmedica/pendientes/proc-get-orden-medica-obra-social.sql` (`PROC_GET_ORDEN_MEDICA`: salida `OBRA_SOCIAL VARCHAR(50)` al final, LEFT JOIN `ENTIDADES`) con su respaldo de la task 1.1. Después confirmar que lo aplicado coincide con el archivo (checksum) y que `OBRA_SOCIAL` es la salida 13.

## 2. Dependencias

- [x] 2.1 Mostrar al desarrollador la tabla de la dependencia a linkear (`PROC_SET_INNOVAME_TO_OS`, webservice 111741833, que usa `btn_seleccionaOs`) y, con su confirmación explícita, ejecutar `linkear_webservice_formulario` sobre 1000010195. Verificar con `listar_webservices_del_formulario`.

## 3. Controles, eventos y JS de la cabecera

- [x] 3.1 `crear_control` en `CONTROL_FORM_11208982` de un INPUT SEARCH (tipo 34), título "Obra social", `col-md-4`, `ID` `search_os`. Después `mover_control` con `nuevoControlAnteriorId` = `divObservaciones` (11208985), porque la tool ubica el control antes del de referencia. Confirmar en `PROCESOS_SISTEMAS_CONTROLES` (última versión de cada control) el orden: `COD_ORDEN_MEDICA`, `COD_TIPO_ORDEN_MEDICA`, `cbo_matricula`, `NRO_AFILIADO`, `search_os`, `divObservaciones`, botón.
- [x] 3.2 `crear_control` en la raíz (`contenedorPadreId` 0) de un HTMLBOX (tipo 29), `col-md-1`, con `TEXTO` = el `TEXTO` del control 11258120 del Recetario. Verificar en `PROCESOS_SISTEMAS_CONTROLES` (última versión) que `HASH(TEXTO)` y `CHAR_LENGTH(TEXTO)` del control nuevo son iguales a los del 11258120 (hoy 12.515 caracteres). Si difieren, corregir con `modificar_control` y volver a verificar.
- [x] 3.3 `crear_evento_control` `ClickBuscar` (3000) sobre `search_os`, con el código del Recetario: `$("#rsGridFilterField").val($("#search_os").val()); runRsFetch(); rsModalApi.show();`.
- [x] 3.4 `crear_evento_control` `ClickLimpiar` (3005) sobre `search_os`: `$("#search_os").val(""); _COD_OBRASOCIAL = null; _COD_PLANOBRASOCIAL = null;`.
- [x] 3.5 Editar `eventos/1000010195-FORM_SCRIPTS.js` con Edit (sin append) y releerlo en frío contra una copia del original, para confirmar que solo hay agregados:
  - agregar `var _COD_OBRASOCIAL = null;`, `var _COD_PLANOBRASOCIAL = null;` y `function btn_seleccionaOs(obj)`, copiada del Recetario (líneas 1364–1393) sin los `console.log`. En `resultados.length == 0` agregar `BSAlert("No se pudo registrar la obra social seleccionada")`;
  - en `insertarOrdenMedica()`: validar `_COD_OBRASOCIAL` antes que matrícula y afiliado (`BSAlert("Falta seleccionar la obra social")` + `return`). Agregar `COD_OBRA_SOCIAL: _COD_OBRASOCIAL` a los parámetros, y `COD_PLAN_OBRA_SOCIAL` solo si `_COD_PLANOBRASOCIAL` tiene valor;
  - en `getOrdenMedica()`: `$("#search_os").val(orden.OBRA_SOCIAL)`, `_COD_OBRASOCIAL = orden.COD_OBRA_SOCIAL`, `_COD_PLANOBRASOCIAL = orden.COD_PLAN_OBRA_SOCIAL`.
- [x] 3.6 `compilar_y_previsualizar` del formulario 1000010195 y esperar `exitoso: true`. Con lectura fresca, verificar:
  - en `form.json`: `search_os` (tipo 34, `col-md-4`, eventos 3000/3005, orden después de `NRO_AFILIADO`) y el HTMLBOX en la raíz;
  - en `form.html`: el input de búsqueda `search_os`, y `rsLookupModal`, `rsGridFilterField` y la llamada a `FuncionExterna('innovamedOS'` presentes una sola vez.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): `ordenmedica` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico. No hay spec que escribir. Correr `npm test -- -g "ordenmedica"` desde la raíz del repo. Ojo: en AREVALO el smoke está bloqueado hoy porque el `iframe-global` del shell intercepta los clicks (visto en `gr-ordenmedica-cabecera-matricula-afiliado`). Registrar el resultado real. **Resultado (2026-10-23):** falla por el `iframe-global` del shell, que intercepta el click en `COD_TIPO_ORDEN_MEDICA` antes de llegar a `search_os`; el desarrollador dio la task por cerrada con la verificación manual (4.2).
- [x] 4.2 Verificación manual (`innovamedOS` es una API externa con datos reales que el smoke no ejercita):
  - buscar escribiendo un texto: el modal se abre filtrado;
  - elegir una OS con plan: el nombre queda en `search_os`;
  - limpiar: al generar, avisa que falta la OS;
  - elegir de nuevo y generar: comprobar con `firebird-lectura` que la orden quedó con `COD_OBRA_SOCIAL`/`COD_PLAN_OBRA_SOCIAL`;
  - reabrir la orden: se ve el nombre de la OS.

  Requiere confirmación del desarrollador (captura o descripción de lo visto).
