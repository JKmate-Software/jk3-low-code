# Tasks

## 1. Respaldo de los SPs existentes

- [x] 1.1 Extraer con `extract_ddl` (`jk3-TEPIC`) el DDL vigente de `PRV_VAL_RENG_ORIG_DIV_PROV`, `PRV_CALC_DIV_RENGLON_PROV` y `PROC_INS_DIV_RENGLON_PROV` a `db-scripts/modificarComprobantesProveedores/rollback/`: `01-prv-val-reng-orig-div-prov-sin-cond-cc-rollback.sql`, `02-prv-calc-div-renglon-prov-contab-prorrateo-rollback.sql` y `03-proc-ins-div-renglon-prov-traslado-cond-rollback.sql`. Verificar que cada archivo tiene el `CREATE OR ALTER` completo. Comparar contra los scripts de `pendientes/`, que parten de `aplicados/20261120-01`, `20261120-02` y `20261120-15`: si la base difiere, ajustar el script antes de aplicar.

## 2. Scripts de BD (con `jkmate-apply`, confirmación explícita, en DESARROLLO)

- [x] 2.1 `PRV_VAL_RENG_ORIG_DIV_PROV`: las condicionales de centro de costo dejan de bloquear. Script `db-scripts/modificarComprobantesProveedores/pendientes/01-prv-val-reng-orig-div-prov-sin-cond-cc.sql`. Verificar con `SELECT * FROM PRV_VAL_RENG_ORIG_DIV_PROV(<cod contabilizado con COND_CC>, <orden>, 0)`: `MENSAJE_ERROR` tiene que ser nulo.
- [x] 2.2 `PRV_CALC_DIV_RENGLON_PROV`: en un contabilizado, misma alícuota e importes prorrateados. Script `pendientes/02-prv-calc-div-renglon-prov-contab-prorrateo.sql`. Verificar con datos (staging cargado con `PROC_SET_SEMI_DIV_RENG_PROV`):
  - Un contabilizado con destinos de la misma cuenta y alícuota: la suma de cada importe es igual a la del original y cada fila cierra contra su `TOTAL`.
  - Un destino de otra alícuota: devuelve el mensaje de alícuota.
  - Un no contabilizado: el resultado es igual al de antes del cambio.
- [x] 2.3 `PROC_INS_DIV_RENGLON_PROV`: traslado de condicionales. Script `pendientes/03-proc-ins-div-renglon-prov-traslado-cond.sql` (aplicado; su traslado de alícuotas se corrige en 2.6). Verificar después de 2.6, en un contabilizado:
  - Cada renglón nuevo tiene sus copias de `DET_COMPRO_PROV_COND_CC`, y por condicional la suma de `IMPORTE_REFERENCIA` es igual a la del original.
  - Cada renglón nuevo tiene sus filas de `DET_COMPROBANTES_PROV_ALICUOTAS` (`ORDEN_DETALLE` = el renglón nuevo): por alícuota la suma de `IMPORTE` es igual a la original y la fila de IVA es igual al `IVA` del renglón. Cada una tiene sus `DET_COMPRO_PROV_ALI_COND_CC`, con la suma por condicional igual a la original.
  - No quedan filas de detalle, condicionales ni alícuotas del renglón original.
  - `ASIENTOS_MODULOS`, `DET_ASIENTOS_MODULOS` e `IMPUTACIONES_DET_MOD` del comprobante quedan sin cambios (contar antes y después).
- [x] 2.6 `PROC_INS_DIV_RENGLON_PROV`: corrige el traslado de alícuotas del 03 (design.md Decisión 3). Script `pendientes/04-proc-ins-div-renglon-prov-traslado-alicuotas.sql`, respaldo `rollback/04-proc-ins-div-renglon-prov-traslado-alicuotas-rollback.sql` (versión del 03 extraída de la base).
- [x] 2.4 Verificar (otra vez después de 2.6) `RDB$VALID_BLR = 1` de `PRV_VAL_RENG_ORIG_DIV_PROV`, `PRV_CALC_DIV_RENGLON_PROV`, `PROC_INS_DIV_RENGLON_PROV`, `PRV_CALC_CAMBIO_ART_PROV`, `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_SEMI_DIV_RENG_PROV`.
- [x] 2.5 Cambio de artículo sin regresión: en un contabilizado, `SELECT * FROM PRV_CALC_CAMBIO_ART_PROV(...)` con un artículo de misma cuenta y alícuota devuelve los importes del original. Con otra alícuota devuelve "El comprobante está contabilizado y el artículo X no tiene la misma alícuota que el renglón del artículo Y."

## 3. Formulario

- [x] 3.1 Sin cambios estructurales ni de eventos para la división (la impresión va en el grupo 5): no se usa ninguna tool MCP de estructura para la división. Para confirmarlo, revisar en `eventos/1111210261-FORM_SCRIPTS.js` que la división muestra el `MENSAJE_ERROR` de `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_DIV_RENGLON_PROV` con `BSAlert` y llena `GRILLA_DIVISION` con los importes que devuelve la base.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): `modificarComprobantesProveedores` ya está en `playwright/formularios.json`, así que lo cubre el ritual smoke genérico, sin spec propia. Correr `npm test -- -g "modificarComprobantesProveedores"` y verificar que pasa.
- [x] 4.2 Testing con Claude in Chrome, contra DESARROLLO:
  - Abrir un comprobante contabilizado con condicionales, dividir un renglón en dos artículos de la misma cuenta y alícuota, ver la previsualización prorrateada en `GRILLA_DIVISION` y confirmar.
  - Repetir con un artículo de otra alícuota y verificar el `BSAlert` con el mensaje de alícuota.
  - Documentar los comprobantes usados.
  - Resultado (2026-11-21): comprobante 22832 (0-0000-00000060, asiento 430759 / contable 787903), renglón 1 `EDIF-1058` (TOTAL 13050, NETO 11250, IVA 1800, condicional 30 'CENTRO COSTO' 11250, alícuota 77 IVA 1800 con condicionales 30 y 31 'ALICUOTAS' de 1800). Con `EDIF-0001` + `EDIF-1001` (6525 c/u) `btnCalcularDivision` mostró "El comprobante está contabilizado y el artículo EDIF-1001 no tiene la misma alícuota que el renglón del artículo EDIF-1058.". Con `EDIF-0001` + `EDIF-0002` (6525 c/u) la previsualización dio NETO 5625 / IVA 900 / centro de costo CANTERA (147) en cada uno y la división se confirmó: renglones 2 y 3 con condicional 30 de 5625 c/u, alícuotas ORDEN 2 y 3 (`ORDEN_DETALLE` 2 y 3, alícuota 77, 900 c/u) con condicionales 30 y 31 de 900 c/u; sin filas del renglón 1 ni staging; asiento de módulo sin cambios (1 cabecera, 3 renglones 13050/13050, 2 imputaciones 13050).
- [x] 4.3 Verificación manual (confirmación del desarrollador, con captura): después de dividir un renglón de un contabilizado, el asiento contable del comprobante y los listados de la DIOT muestran los artículos nuevos con el mismo IVA total.

## 5. Impresión del comprobante y sus asientos (design.md Decisión 5)

- [x] 5.1 `PROC_GET_COMP_PROV_COM_X_COD`: agrega `COD_ASIENTO_MODULO` y `COD_ASIENTO_CONTABLE` al final. Script `pendientes/05-proc-get-comp-prov-com-x-cod-asientos.sql`, respaldo `rollback/05-proc-get-comp-prov-com-x-cod-asientos-rollback.sql`. Verificar con `SELECT COD_EMPRESA, COD_ASIENTO_MODULO, COD_ASIENTO_CONTABLE FROM PROC_GET_COMP_PROV_COM_X_COD(<cod>)`:
  - el 22832 devuelve 430759 / 787903;
  - uno con asiento de módulo sin contabilizar devuelve el asiento de módulo y nulo;
  - uno sin `ASIENTOS_MODULOS` devuelve los dos nulos.

  Además, `RDB$VALID_BLR = 1`.
- [x] 5.2 Linkear al formulario el webservice `PROC_GET_FORMATO_COMPROBANTE` y los reportes `reporteAsientoModulos` y `crAsientosContablesModulos`. Verificar con `listar_webservices_del_formulario` y `listar_reportes_del_formulario`.
- [x] 5.3 Crear en `CONTROL_FORM_111122733`, después de `btnArchivos`, tres BUTTON (`COD_TIPO_CONTROL` 25) con `RESPONSIVE` `col-md-2`: `btnImprimirComprobante` ("Imprimir comprobante"), `btnImprimirAsientoModulo` ("Imprimir asiento módulo") y `btnImprimirAsiento` ("Imprimir asiento contable").
- [x] 5.4 Eventos y JS:
  - `click` de cada botón con `crear_evento_control`, verificando antes en `skills/esquema-eventos.json` que el BUTTON admite `click`.
  - En `FORM_SCRIPTS.js`: `imprimirComprobante`, `imprimirAsientoModulo`, `imprimirAsientoContable`, `actualizarBotonesImpresion(datos)` (llamada desde `cargarDatosBasicosComprobante`) y `refrescarBotonesImpresion(codComprobante)` (llamada después de confirmar una división o un cambio de artículo; al guardar, el formulario se limpia con `FORM_ONLOAD`).
  - En `FORM_ONLOAD.js`: los tres botones deshabilitados.

  Cada evento editado se escribe completo y se relee en frío contra el original. Depende de 5.1 y 5.2.
- [x] 5.5 Compilación y verificación: `compilar_y_previsualizar` con `exitoso: true`, y en `form.json`/`form.html` los tres botones dentro de `CONTROL_FORM_111122733` con sus eventos.
- [x] 5.6 Testing con Claude in Chrome contra DESARROLLO:
  - 22832 (contabilizado): los tres botones habilitados y cada uno abre su reporte con los datos del comprobante o del asiento.
  - Un comprobante con asiento de módulo sin contabilizar: `btnImprimirAsiento` deshabilitado.
  - Un comprobante sin asiento: los dos de asiento deshabilitados.
  - Limpiar deja los tres deshabilitados.

  Documentar los comprobantes usados.
  - Resultado (2026-11-21):
    - Al abrir el formulario, los tres botones están deshabilitados.
    - 22895 (C-FCCA-00155238, asiento de módulo 431395 sin contabilizar): comprobante y asiento de módulo habilitados, asiento contable deshabilitado.
    - 22906 (O-0000-00001114, sin asiento): solo el de comprobante habilitado.
    - 22832 (0-0000-00000060): los tres habilitados.
      - `btnImprimirComprobante` abrió `FacturaProv` (`COD_COMPROBANTE_PROVEEDOR_ING` 22832) con los renglones `EDIF-0001`/`EDIF-0002`, neto 11250 e IVA 1800.
      - `btnImprimirAsientoModulo` abrió `reporteAsientoModulos` (430759).
      - `btnImprimirAsiento` abrió `crAsientosContablesModulos` (`PCOD_ASIENTO` 787903, `COD_EMPRESA_ENTRADA` 1), con un total de 13050/13050.
    - Limpiar volvió a dejar los tres deshabilitados.

## Workflow follow-up

- Archivar el change con `jkmate-archive` y subir la migración de los cuatro SPs a ClienteFlutterMigraciones.
