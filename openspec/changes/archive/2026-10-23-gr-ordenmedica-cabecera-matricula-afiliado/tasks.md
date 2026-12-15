## 1. Script de BD

- [x] 1.1 Verificar con `firebird-lectura` que `PROC_GET_ORDEN_MEDICA` sigue igual a `db-scripts/ordenmedica/aplicados/20261023-proc-get-orden-medica-nuevos-campos.sql` (1 entrada, 12 salidas) y extraer su `CREATE OR ALTER` actual completo a `db-scripts/ordenmedica/rollback/proc-get-orden-medica-matricula-rollback.sql`, comparando el cuerpo contra `RDB$PROCEDURE_SOURCE`.
- [x] 1.2 Aplicar `db-scripts/ordenmedica/pendientes/proc-get-orden-medica-matricula.sql` (`PROC_GET_ORDEN_MEDICA`: salida `MATRICULA_MEDICO VARCHAR(40)` al final) con su respaldo de la task 1.1. Después confirmar en `RDB$PROCEDURE_PARAMETERS` que `MATRICULA_MEDICO` es la salida 12 y que las 12 anteriores no cambiaron.

## 2. Controles y evento de la cabecera

- [x] 2.1 `crear_control` en `CONTROL_FORM_11208982` de un SELECT AJAX (`COD_TIPO_CONTROL` 17; confirmar el nombre con `listar_tipos_control`), título "Matrícula médico", `col-md-4`, con propiedades `ID` `cbo_matricula`, `DATASET` = el mismo SQL de `cbo_matricula` del Recetario (`select M.COD_MATRICULA_MEDICO , T.CODIGO || M.MATRICULA AS NOMBRE from MATRICULAS_MEDICOS M inner join TIPOS_MATRICULAS_MEDICOS T ON T.COD_TIPO_MATRICULA_MEDICO = M.COD_TIPO_MATRICULA_MEDICO WHERE M.COD_MEDICO = @COD_PROVEEDOR`), `CAMPO_CLAVE_DATASET` `COD_MATRICULA_MEDICO`, `CAMPO_DESC_DATASET` `NOMBRE`, `CAMPO_FILTRO` `COD_PROVEEDOR`.
- [x] 2.2 `crear_control` en `CONTROL_FORM_11208982` de un INPUT TEXT (`COD_TIPO_CONTROL` 1), título "Nro. afiliado", `col-md-4`, `ID` `NRO_AFILIADO`, con largo máximo de 50 caracteres (propiedad de longitud según `skills/esquema-propiedades` del formulario).
- [x] 2.3 `mover_control`: `cbo_matricula` justo después de `COD_TIPO_ORDEN_MEDICA` (10001661), y `NRO_AFILIADO` justo después de `cbo_matricula`.
- [x] 2.4 `crear_evento_control` `onSearch` (evento 25, permitido para el tipo 17 en `skills/esquema-eventos.json`) sobre `cbo_matricula`, con el código `JKSelectInstances['cbo_matricula'].filtros = {COD_PROVEEDOR: _cod_proveedor};`.
- [x] 2.5 Editar `eventos/1000010195-FORM_SCRIPTS.js` escribiendo el archivo completo (sin append), y releerlo en frío contra el original para confirmar que no se perdió código:
  - en `insertarOrdenMedica()`: tomar `$("#cbo_matricula").val()` y `$("#NRO_AFILIADO").val()`. Si falta la matrícula, mostrar `BSAlert("Falta seleccionar la matrícula del médico")` y salir. Si falta el afiliado, mostrar `BSAlert("Falta el nro. de afiliado")` y salir. Validar con `!valor`. Si están los dos, agregar `COD_MATRICULA_MEDICO` y `NRO_AFILIADO` a los parámetros de `setInsertaOrdenMed`;
  - en `getOrdenMedica()`: si `orden.COD_MATRICULA_MEDICO` tiene valor, `JKSelectInstances["cbo_matricula"].selectItem(orden.COD_MATRICULA_MEDICO, orden.MATRICULA_MEDICO)`, y siempre `$("#NRO_AFILIADO").val(orden.NRO_AFILIADO)`.
- [x] 2.6 `compilar_y_previsualizar` del formulario 1000010195 y esperar `exitoso: true`. Con lectura fresca, buscar en `form.json` los `ID` `cbo_matricula` y `NRO_AFILIADO` (tipo, `RESPONSIVE` `col-md-4`, `DATASET`, `CAMPO_FILTRO`, evento `CBO_MATRICULA_ONSEARCH`, orden después de `COD_TIPO_ORDEN_MEDICA`), y en `form.html` que se rendericen como un SELECT AJAX y como un `<input>` de texto, sin estilos en línea.

## 3. Testing

- [X] 3.1 Testing automatizado (Playwright): `ordenmedica` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico (`playwright/specs/_smoke.spec.js`): verifica que el formulario abre, que el combo nuevo se despliega y que el input acepta texto. No hay spec que escribir. Correr `npm test -- -g "ordenmedica"` con el toolchain externo (sin `npm install` en el repo).
- [X] 3.2 Verificación manual (requiere un médico logueado con matrículas y datos reales de sesión, que el smoke no tiene):
  - el combo `cbo_matricula` lista solo las matrículas del médico logueado;
  - `BGENERAR` sin matrícula y después sin nro. de afiliado muestra cada aviso y no genera;
  - con los dos cargados, genera la orden y queda grabada con `COD_MATRICULA_MEDICO`/`NRO_AFILIADO` (comprobar en `ORDENES_MEDICAS` con `firebird-lectura`);
  - al reabrirla se ven la matrícula y el nro. de afiliado.

  Requiere confirmación del desarrollador (captura o descripción de lo visto).
