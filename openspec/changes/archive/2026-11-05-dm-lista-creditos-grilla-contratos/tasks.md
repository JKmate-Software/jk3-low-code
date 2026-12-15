## 1. Base de datos

- [x] 1.1 Respaldo de `PROC_GET_CREDITOS_X_NRO_DOC`: volver a extraer el DDL con `extract_ddl` (jk3-DESARROLLO) y confirmar que coincide con `db-scripts/lista_creditos/rollback/proc-get-creditos-x-nro-doc-contratos-rollback.sql` (actualizarlo si cambió). Verificación: el archivo refleja el DDL vigente antes del `ALTER`.
- [x] 1.2 Aplicar `db-scripts/lista_creditos/pendientes/proc-get-creditos-x-nro-doc-contratos.sql` (flujo de confirmación de `jkmate-apply`). Verificación: `SELECT * FROM PROC_GET_CREDITOS_X_NRO_DOC('<nro doc de un cliente con el crédito 26142>')` devuelve dos filas para esa propuesta (contratos 19298 y 36613), con `PROPUESTA` `16777 / Cont: 225` y `COD_CREDITO` = el mayor crédito activo de esa propuesta del cliente.
- [x] 1.3 Verificar exclusiones con SELECT sobre DESARROLLO: un cliente con un crédito sin propuesta no recibe filas por ese crédito, y un contrato con `FECHA_BAJA` no aparece. Verificación: resultados de las consultas anotados en la tarea.
  - Resultado (2026-11-05): doc `2079299` (crédito 26142) devuelve contratos 19298 y 36613 con `COD_CREDITO` 26142. Doc `2376834` (cliente 242291, un solo crédito activo y sin propuesta) devuelve 0 filas. Doc `1270755` (cliente 42287): la propuesta 362 tiene el crédito activo 10362, pero su único contrato (362) tiene `FECHA_BAJA` 2012-01-23 y no aparece. Solo sale el contrato 13152 (propuesta 13704, crédito 13730).
- [x] 1.4 Ajuste (pedido del desarrollador): incluir todos los contratos y créditos. Respaldo del SP vigente (versión 1.2) en `db-scripts/lista_creditos/rollback/proc-get-creditos-x-nro-doc-incluir-inactivos-rollback.sql`, extraído con `extract_ddl`. Verificación: coincide con el DDL vigente antes del `ALTER`.
- [x] 1.5 Aplicar `db-scripts/lista_creditos/pendientes/proc-get-creditos-x-nro-doc-incluir-inactivos.sql` (flujo de confirmación de `jkmate-apply`). Verificación con SELECT sobre DESARROLLO:
  - doc `1270755`: aparece el contrato 362 (dado de baja) con `COD_CREDITO` 10362;
  - una propuesta del cliente sin créditos activos aparece con el mayor `COD_CREDITO` de todos;
  - doc `2079299`: sigue con 19298/36613 y `COD_CREDITO` 26142.
  - Resultado (2026-11-05, aplicado por el agente con `firebird-desarrollo`):
    - doc `1270755`: aparece el contrato 362 (`ESTADO_CONT` BAJA, crédito 10362) junto al 13152.
    - doc `3815950`: la propuesta 19102 no tiene créditos activos y aparece el contrato 20580 con `COD_CREDITO` 22223, el mayor de todos.
    - doc `2079299`: mantiene 19298/36613 con el crédito 26142 y suma 19202, 19208 y 19216, que son propuestas con créditos no activos.

## 2. Grilla `GRILLA_DATOS`

- [x] 2.1 `modificar_columna_grilla` (formId `111741681`, idGrilla `1117411994`) sobre la columna `CONTROL_GRID_1117411994_1`: `CAMPO` = `PROPUESTA` (el título "Nro contrato" se mantiene).
- [x] 2.2 `modificar_columna_grilla` sobre la columna `CONTROL_GRID_1117411994_2`: `CAMPO` = `ESTADO_CONT`, `TITULO` = "Estado contrato".
- [x] 2.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json` buscando `CONTROL_GRID_1117411994_1` y `_2`. Verificación: `CAMPO`/`TITULO` correctos en esas dos columnas y `CONTROL_GRID_1117411994_5` (`DESCRIPCION`) y `_3` (`REPORTE`) sin cambios (si `ordenColumna` tomó otra columna, corregir).
  - Resultado: `ordenColumna` corresponde a `ORDEN`. Además, `modificar_columna_grilla` sobrescribió `POSICION` de `_2` con 2 (quedaba antes de Descripción); se restauró con `POSICION: 3` y se recompiló. Orden final: Nro contrato, Descripción, Estado contrato, Informe.

## 3. JS del formulario

- [x] 3.1 Editar el evento existente `eventos/111741681-FORM_ONLOAD.js`: agregar `FuncionesGrillas.ocultarSeleccion("GRILLA_DATOS");` antes de `cargarDatosCliente();`. Releer en frío `FORM_ONLOAD` y `FORM_SCRIPTS` (este último sin cambios: `descargarReporte` y el armado de `REPORTE` intactos).
  - Nota: primero se puso después de `llenarGrilla` en `FORM_SCRIPTS`. El smoke (4.1) falló con `Cannot read properties of undefined (reading 'style')`, así que se movió a `FORM_ONLOAD`, que es el patrón de otros formularios. `FORM_SCRIPTS` quedó como el original (v38) y `FORM_ONLOAD` está en la v3.
- [x] 3.2 `compilar_y_previsualizar` (esperar `exitoso: true`). Verificación: relectura fresca del `.js` montado con la línea nueva.

## 4. Testing automatizado (Playwright)

- [x] 4.1 `lista_creditos` ya está en `playwright/formularios.json`: lo cubre el smoke genérico (`playwright/specs/_smoke.spec.js`), sin spec nuevo. Correr `npm test -- -g "lista_creditos"` y verificar verde (solo indica que el formulario abre y la grilla responde, no valida los datos).

## 5. Verificación manual

- [x] 5.1 Abrir el formulario en el portal de autogestión con un usuario cuyo `ALIAS` sea el documento de un cliente con varias propuestas (incluida una con dos contratos; por ejemplo, doc `2079299`, que devuelve 5 filas, y doc `1270755`, que muestra el contrato 362 en BAJA). Confirmar con captura: sin columna "SEL", una fila por contrato, columnas "Nro contrato" / "Descripción" / "Estado contrato" con los valores de `contratosClientesPar`, y tiempo de carga aceptable.
- [x] 5.2 Descargar el informe desde una fila y confirmar que corresponde al mayor crédito activo de esa propuesta. Confirmación del desarrollador con captura o descripción de lo visto.
  - Resultado (2026-11-05): el desarrollador lo verificó en el portal y confirmó que 5.1 y 5.2 están OK.
