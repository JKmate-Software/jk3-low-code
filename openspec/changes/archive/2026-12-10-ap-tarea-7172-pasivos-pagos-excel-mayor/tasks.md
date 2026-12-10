## 1. Base de datos (`db-scripts/consulta_saldos_pasivos/`)

- [x] 1.1 Respaldar `PRV_GET_SALDOS_PASIVOS_CORTE` tal como está en DESARROLLO con `extract_ddl` (envuelto en
  `SET TERM`) en `rollback/PRV_GET_SALDOS_PASIVOS_CORTE-rollback.sql`, antes de aplicar 1.3.
- [x] 1.2 Respaldar `PROC_LIST_SALDOS_PASIVOS_CORTE` igual, en `rollback/PROC_LIST_SALDOS_PASIVOS_CORTE-rollback.sql`,
  antes de aplicar 1.5.
- [x] 1.3 `pendientes/01-prv-get-saldos-pasivos-corte.sql`: `P_INCLUIR_CANCELADOS SMALLINT DEFAULT 0` en el privado
  (D1). Va antes que 1.5 y 1.7.
- [x] 1.4 `pendientes/02-prv-get-pagos-pasivo-corte.sql`: privado nuevo `PRV_GET_PAGOS_PASIVO_CORTE` (D3).
- [x] 1.5 `pendientes/03-proc-list-saldos-pasivos-corte.sql`: parámetro nuevo, salida en el orden de la grilla, sin
  `EMPRESA` y con `COD_CUENTA` (D2).
- [x] 1.6 `pendientes/04-proc-list-pagos-pasivo-corte.sql`: público nuevo `PROC_LIST_PAGOS_PASIVO_CORTE` (D4).
- [x] 1.7 `pendientes/05-proc-list-mayor-pasivos-corte.sql`: público nuevo `PROC_LIST_MAYOR_PASIVOS_CORTE` (D5).
- [x] 1.8 Verificar en DESARROLLO por `firebird-desarrollo`: con `P_INCLUIR_CANCELADOS = 0`,
  `PROC_LIST_SALDOS_PASIVOS_CORTE` devuelve las mismas filas y totales que antes para un mismo filtro; con 1 suma
  los de saldo ≤ 0; para un pasivo con pagos, la suma de `PROC_LIST_PAGOS_PASIVO_CORTE` es su `PAGADO_CORTE`; en
  `PROC_LIST_MAYOR_PASIVOS_CORTE` el `SALDO` de la última fila de cada pasivo es su `SALDO_CORTE`.

## 2. Webservices

- [x] 2.1 `PROC_LIST_SALDOS_PASIVOS_CORTE`: `agregar_parametro_webservice` `P_INCLUIR_CANCELADOS` (tipo como los
  flags `SMALLINT` existentes; confirmar con `consultar_parametros_webservice` de un webservice con flag) y
  `modificar_webservice` con `SSQL` `SELECT * FROM PROC_LIST_SALDOS_PASIVOS_CORTE(@P_FECHA_DESDE, @P_FECHA_HASTA,
  @P_FECHA_CORTE, @P_NRO_DOCUMENTO, @P_COD_CUENTA, @P_INCLUIR_CANCELADOS)`. Verificar con
  `consultar_parametros_webservice`.
- [x] 2.2 `crear_webservice_desde_procedure` `PROC_LIST_PAGOS_PASIVO_CORTE`, linkeado a 111741710; revisar sus
  parámetros con `consultar_parametros_webservice`.
- [x] 2.3 `crear_webservice_desde_procedure` `PROC_LIST_MAYOR_PASIVOS_CORTE`, linkeado a 111741710; revisar sus
  parámetros.

## 3. Formulario `111741710-consulta_saldos_pasivos` (estructura)

- [x] 3.1 `crear_control` `CHK_INCLUIR_CANCELADOS` (INPUT CHECK, 2), título "Incluir cancelados", en
  `DIV_FILTROS` antes de `BTN_BUSCAR`, `RESPONSIVE` `col-md-2`.
- [x] 3.2 `crear_control` `BTN_EXPORTAR_MAYOR` (BUTTON, 25), título "Excel detallado", en `DIV_FILTROS` después
  de `BTN_EXPORTAR`, `RESPONSIVE` `col-md-2`.
- [x] 3.3 `GRILLA_SALDOS`: `eliminar_columna_grilla` `EMPRESA` (`CONTROL_GRID_1117412425_8`) y
  `modificar_columna_grilla` de las demás con `POSICION` explícita: 1 Fecha, 2 Nro. documento, 3 Monto original,
  4 Pagado al corte, 5 Saldo al corte, 6 Comprobante, 7 Tercero, 8 Cuenta fondo, 9 Concepto, 10 Leyenda. Las
  tres columnas de importes con `CLASE` `jk_Numero` (GRID-02).
- [x] 3.4 `crear_control` `GRILLA_PAGOS` (SELGRID, 20), título "Pagos del pasivo seleccionado", `col-md-12`,
  debajo de `GRILLA_SALDOS` (antes de `DIV_TOTALES`), y `agregar_columna_grilla`: `FECHA` (Fecha),
  `NRO_COMPROBANTE` (Comprobante), `TIPO_COMPROBANTE` (Tipo de comprobante), `CONCEPTO` (Concepto),
  `MONTO_PAGADO` (Importe pagado, `jk_Numero`), con `POSICION` 1 a 5.
- [x] 3.5 `compilar_y_previsualizar` y verificar en una lectura fresca de `form.json`/`form.html` los controles
  `CHK_INCLUIR_CANCELADOS`, `BTN_EXPORTAR_MAYOR`, `GRILLA_PAGOS` y el orden de columnas de `GRILLA_SALDOS`.

## 4. Formulario (eventos)

- [x] 4.1 `eventos/111741710-FORM_SCRIPTS.js` (existente, código completo y relectura en frío contra el
  original): `obtenerFiltros()` envía `P_INCLUIR_CANCELADOS` 1/0; `limpiarResultado()` vacía también
  `GRILLA_PAGOS`; mensaje de búsqueda vacía sin "con saldo" cuando el check está marcado; funciones nuevas
  `cargarPagosPasivo(fila)` (llama `PROC_LIST_PAGOS_PASIVO_CORTE` con `COD_MOVIMIENTO_FONDO`, `COD_CUENTA`,
  `ITEM` de la fila y `ultimosFiltros.P_FECHA_CORTE`; formatea `FECHA`; avisa sin pagos, `RESULTADO = 0` y
  `callbackError` con `BSAlert`) y `exportarExcelMayor()` (mismo patrón que `exportarExcel()` sobre
  `PROC_LIST_MAYOR_PASIVOS_CORTE`, archivo `Mayor pasivos al <fecha>`).
- [x] 4.2 Confirmar que `SeleccionFila` (2010) figura para el tipo 20 en `relaciones_controles` de
  `skills/esquema-eventos.json` y `crear_evento_control` `SeleccionFila` en `GRILLA_SALDOS`: con `checked`,
  `cargarPagosPasivo(FuncionesGrillas.fila("GRILLA_SALDOS", row))`; sin `checked`, vacía `GRILLA_PAGOS` (D6).
- [x] 4.3 `crear_evento_control` `click` en `BTN_EXPORTAR_MAYOR`: `exportarExcelMayor();`.
- [x] 4.4 `compilar_y_previsualizar` y verificar en fresco `form.html`. En la vista previa, comprobar que
  seleccionar una fila de `GRILLA_SALDOS` dispara `SeleccionFila`; si no se dispara con `MULTISELECCION 0`,
  aplicar la mitigación de design.md (Riesgos) y volver a compilar.

## 5. Verificación

- [x] 5.1 Testing automatizado (Playwright): `consulta_saldos_pasivos` (111741710) no está en
  `playwright/formularios.json` (generado el 2026-10-13, antes del formulario). Agregarlo al manifiesto
  regenerándolo según `playwright/README.md` ("Regenerar el manifiesto de formularios") y correr
  `npm test -- -g "consulta_saldos_pasivos"`: el ritual smoke genérico lo cubre, no hace falta spec puntual.
- [ ] 5.2 Testing con Claude in Chrome (vista previa del formulario en DESARROLLO): buscar con y sin "Incluir
  cancelados", seleccionar un pasivo con pagos y comprobar que la suma de `GRILLA_PAGOS` es su Pagado al corte,
  deseleccionarlo, y descargar los dos Excel.
- [ ] 5.3 Verificación manual en Plenitud (datos reales, fuera del alcance de DESARROLLO), con confirmación del
  desarrollador: escenarios del spec con N-0101-00000063 (incluir cancelados), pagaré E-1023-00001613 (pagos y
  mayor al 30/06/2026) y movimiento 1658839 de la cuenta 13718 (débito neteado en el mayor), y que el Excel
  detallado se abre con columnas Debe/Haber/Saldo legibles.

## Workflow follow-up

- Al archivar: llevar los SPs a Plenitud por migraciones (ClienteFlutterMigraciones) y enviar el formulario
  111741710 a la central (`jkmate-form-checkout`).
