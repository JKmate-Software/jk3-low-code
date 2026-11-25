# Tasks

Formulario: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/` (en adelante `<form>`).
Leer `<form>/AGENTS.md` antes de empezar. Ver design.md para las decisiones.
Scripts en `db-scripts/modificarComprobantesProveedores/` (`pendientes/`, `rollback/`).

Comprobantes de prueba en DESARROLLO:
- **Contabilizado con condicionales**: 7327 (0-0000-00T-2165, renglón 1, `EDIF-1056`, 1 fila en `DET_COMPRO_PROV_COND_CC`), el caso de producción.
- **No contabilizado con condicionales**: 22898 (usado en la 6892).
- Para la alícuota: buscar con `SELECT` un artículo con la misma `COD_CUENTA_COMPRA` que `EDIF-1056` y la misma alícuota para el proveedor del 7327, y otro con la misma cuenta pero otra alícuota. Si no hay, informarlo y elegir otro contabilizado que sí los tenga.

Cargar el staging con los SPs públicos, no con `INSERT` directo. Las pruebas que graban (`PROC_UPD_CAMBIO_ART_RENG_PROV`) modifican el comprobante: avisar antes cuáles se van a usar.

## 1. Respaldos (antes de aplicar nada)

- [x] 1.1 Extraer con `extract_ddl` de `jk3-TEPIC` la versión vigente de cada SP a `rollback/<nombre del script>-rollback.sql`, envuelta en `SET TERM`: `PRV_VAL_RENG_ORIG_DIV_PROV` (01), `PRV_CALC_DIV_RENGLON_PROV` (02), `PRV_CALC_CAMBIO_ART_PROV` (03), `PROC_INS_SEMI_DIV_RENG_PROV` (04) y `PROC_UPD_CAMBIO_ART_RENG_PROV` (05). Verificar contra `RDB$PROCEDURE_PARAMETERS` que ninguno tenga parámetros con `DEFAULT` que `extract_ddl` haya omitido. En el de 01, nota: restaurarlo exige restaurar antes 02 y 04 (firma de 2 parámetros).

## 2. Base de datos (DESARROLLO)

- [x] 2.1 Aplicar `pendientes/01-prv-val-reng-orig-div-prov-es-cambio.sql`. Si Firebird rechaza el `CREATE OR ALTER` por sus dependientes, parar y consultar. Verificar con `SELECT * FROM PRV_VAL_RENG_ORIG_DIV_PROV(7327, 1, 1)` → `MENSAJE_ERROR` nulo, y `(7327, 1, 0)` → mensaje de dependencias con "no puede dividirse".
- [x] 2.2 Aplicar `pendientes/02-prv-calc-div-renglon-prov-es-cambio.sql`. Verificar `RDB$VALID_BLR` = 1 de `PRV_CALC_DIV_RENGLON_PROV`, `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_DIV_RENGLON_PROV`.
- [x] 2.3 Aplicar `pendientes/03-prv-calc-cambio-art-prov-contab-alicuota.sql`. Verificar `RDB$VALID_BLR` de `PRV_CALC_CAMBIO_ART_PROV`, `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`.
- [x] 2.4 Aplicar `pendientes/04-proc-ins-semi-div-reng-prov-es-cambio.sql` y, sin pausa, hacer 3.1. Verificar: `PROC_INS_SEMI_DIV_RENG_PROV(7327, 1, 1)` → `RESULTADO` 1 y `ES_CONTABILIZADO` 1; `(7327, 1, 0)` → `RESULTADO` 0 con "no puede dividirse"; en un renglón con otra dependencia (`CUENTAS_SECTORES` o circuito) con `1` → `RESULTADO` 0 con "no puede cambiarse de artículo".
- [x] 2.5 Aplicar `pendientes/05-proc-upd-cambio-art-reng-prov-cond-cc.sql`. Verificar `RDB$VALID_BLR` de los 5 SPs del change.
- [x] 2.6 Aplicar `pendientes/06-prv-calc-cambio-art-prov-alicuota-renglon.sql` (la misma alícuota se compara contra los impuestos grabados en el renglón, no contra la configuración actual del original; ver design.md Decisión 2). Verificar `RDB$VALID_BLR` de `PRV_CALC_CAMBIO_ART_PROV`, `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`. Después, previsualización en el contabilizado (`PROC_SET_CAMBIO_ART_RENG_PROV`, 7327 renglón 1): con el artículo de misma cuenta y misma alícuota → `RESULTADO` 1 con los importes y el `COD_CENTRO_COSTO` del original; con el de misma cuenta y otra alícuota → `RESULTADO` 0 con "no tiene la misma alícuota"; con uno de otra cuenta → `RESULTADO` 0 con "no tiene la misma cuenta de compra".
- [x] 2.7 Grabación en el contabilizado (`PROC_UPD_CAMBIO_ART_RENG_PROV`, 7327 renglón 1, con el artículo válido de 2.6). Antes y después: filas de `DET_COMPRO_PROV_COND_CC` del comprobante (`COD_DET_COMP_PROV_CONDI_CC`, `ORDEN`, `COD_CONDICIONAL`, `IMPORTE_REFERENCIA`, `ORIGEN`), `ASIENTOS_MODULOS`/`IMPUTACIONES_DET_MOD` y la suma de `TOTAL`. Esperado: renglón nuevo con el artículo nuevo, mismos importes y CC; condicionales con el `ORDEN` nuevo y el resto igual; asientos y total sin cambios.
- [x] 2.8 No contabilizado (22898): un cambio de artículo sigue borrando las condicionales del renglón y el asiento de módulo, y una previsualización con otra alícuota recalcula `NETO`/`IVA` (comportamiento de la 6892, sin cambios).

## 3. Webservice

- [x] 3.1 Webservice `PROC_INS_SEMI_DIV_RENG_PROV` (pedir checkout si hace falta): `consultar_webservice_por_nombre`, `agregar_parametro_webservice` con `P_ES_CAMBIO_ART` (`Integer`) y `modificar_webservice` con `SSQL` = `SELECT * FROM PROC_INS_SEMI_DIV_RENG_PROV(@P_COD_COMPROBANTE_PROVEEDOR, @P_ORDEN, @P_ES_CAMBIO_ART)`. Verificar con `consultar_parametros_webservice`.

## 4. Formulario

- [x] 4.1 En `<form>/eventos/1111210261-FORM_SCRIPTS.js` (editar el `.js` con el código completo y releerlo en frío): `abrirDivisionRenglon` agrega `P_ES_CAMBIO_ART: 0` a `parametrosAbrir` y `abrirCambioArticulo` `P_ES_CAMBIO_ART: 1`. Sin otros cambios.
- [x] 4.2 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío que la última versión de `FORM_SCRIPTS` en la base contenga los dos `P_ES_CAMBIO_ART` (`form.html` no incluye el JS de eventos). Verificado: `PROCESOS_SISTEMAS_EVENTOS` (proceso 1111210261, tipo 1030), `COD_MODIFICACION` 26, 39294 caracteres (versión 25 + 56).

## 5. Testing

### Testing automatizado (Playwright)
- [x] 5.1 Smoke del formulario (`modificarComprobantesProveedores` ya está en `playwright/formularios.json`): `npm test -- -g "modificarComprobantesProveedores"`. Sin spec nuevo. Pasó en DESARROLLO (1 passed, 2026-11-20).

### Testing con Claude in Chrome (DESARROLLO)
- [x] 5.2 Con un contabilizado con condicionales (otro distinto del 7327 si ya se grabó en 2.7): `BTNCAMBIARARTICULO` abre el modal con `selCambioCentroCosto` deshabilitado en el CC del original; elegir un artículo de otra alícuota muestra el `BSAlert` de alícuota; uno válido muestra la previsualización con los importes del original y al confirmar el renglón nuevo aparece al final con el mismo `TOTAL`. `BTNDIVIDIRRENGLON` sobre el mismo tipo de renglón sigue mostrando el mensaje de dependencias con "no puede dividirse".

### Verificación manual
- [ ] 5.3 El desarrollador confirma con un comprobante contabilizado real que el asiento contable del comprobante (ver asiento desde el formulario) quedó igual después del cambio.
