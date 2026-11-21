# Tasks

## 1. Respaldo de los SPs existentes

- [ ] 1.1 Extraer con `extract_ddl` (`jk3-TEPIC`) el DDL vigente de `PRV_VAL_RENG_ORIG_DIV_PROV`, `PRV_CALC_DIV_RENGLON_PROV` y `PROC_INS_DIV_RENGLON_PROV` a `db-scripts/modificarComprobantesProveedores/rollback/`: `01-prv-val-reng-orig-div-prov-sin-cond-cc-rollback.sql`, `02-prv-calc-div-renglon-prov-contab-prorrateo-rollback.sql` y `03-proc-ins-div-renglon-prov-traslado-cond-rollback.sql`. Verificar que cada archivo tiene el `CREATE OR ALTER` completo. Comparar contra los scripts de `pendientes/`, que parten de `aplicados/20261120-01`, `20261120-02` y `20261120-15`: si la base difiere, ajustar el script antes de aplicar.

## 2. Scripts de BD (con `jkmate-apply`, confirmación explícita, en DESARROLLO)

- [ ] 2.1 `PRV_VAL_RENG_ORIG_DIV_PROV`: las condicionales de centro de costo dejan de bloquear. Script `db-scripts/modificarComprobantesProveedores/pendientes/01-prv-val-reng-orig-div-prov-sin-cond-cc.sql`. Verificar con `SELECT * FROM PRV_VAL_RENG_ORIG_DIV_PROV(<cod contabilizado con COND_CC>, <orden>, 0)`: `MENSAJE_ERROR` tiene que ser nulo.
- [ ] 2.2 `PRV_CALC_DIV_RENGLON_PROV`: en un contabilizado, misma alícuota e importes prorrateados. Script `pendientes/02-prv-calc-div-renglon-prov-contab-prorrateo.sql`. Verificar con datos (staging cargado con `PROC_SET_SEMI_DIV_RENG_PROV`):
  - Un contabilizado con destinos de la misma cuenta y alícuota: la suma de cada importe es igual a la del original y cada fila cierra contra su `TOTAL`.
  - Un destino de otra alícuota: devuelve el mensaje de alícuota.
  - Un no contabilizado: el resultado es igual al de antes del cambio.
- [ ] 2.3 `PROC_INS_DIV_RENGLON_PROV`: traslado de condicionales. Script `pendientes/03-proc-ins-div-renglon-prov-traslado-cond.sql`. Verificar en un contabilizado:
  - Cada renglón nuevo tiene sus copias de `DET_COMPRO_PROV_COND_CC` y `DET_COMPRO_PROV_ALI_COND_CC`, y por condicional la suma de `IMPORTE_REFERENCIA` es igual a la del original.
  - No quedan filas con el `ORDEN` original.
  - `ASIENTOS_MODULOS`, `DET_ASIENTOS_MODULOS` e `IMPUTACIONES_DET_MOD` del comprobante quedan sin cambios (contar antes y después).
- [ ] 2.4 Verificar `RDB$VALID_BLR = 1` de `PRV_VAL_RENG_ORIG_DIV_PROV`, `PRV_CALC_DIV_RENGLON_PROV`, `PROC_INS_DIV_RENGLON_PROV`, `PRV_CALC_CAMBIO_ART_PROV`, `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_SEMI_DIV_RENG_PROV`.
- [ ] 2.5 Cambio de artículo sin regresión: en un contabilizado, `SELECT * FROM PRV_CALC_CAMBIO_ART_PROV(...)` con un artículo de misma cuenta y alícuota devuelve los importes del original. Con otra alícuota devuelve "El comprobante está contabilizado y el artículo X no tiene la misma alícuota que el renglón del artículo Y."

## 3. Formulario

- [ ] 3.1 Sin cambios estructurales ni de eventos: no se usa ninguna tool MCP de estructura y no hace falta `compilar_y_previsualizar`. Para confirmarlo, revisar en `eventos/1111210261-FORM_SCRIPTS.js` que la división muestra el `MENSAJE_ERROR` de `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_DIV_RENGLON_PROV` con `BSAlert` y llena `GRILLA_DIVISION` con los importes que devuelve la base.

## 4. Testing

- [ ] 4.1 Testing automatizado (Playwright): `modificarComprobantesProveedores` ya está en `playwright/formularios.json`, así que lo cubre el ritual smoke genérico, sin spec propia. Correr `npm test -- -g "modificarComprobantesProveedores"` y verificar que pasa.
- [ ] 4.2 Testing con Claude in Chrome, contra DESARROLLO:
  - Abrir un comprobante contabilizado con condicionales, dividir un renglón en dos artículos de la misma cuenta y alícuota, ver la previsualización prorrateada en `GRILLA_DIVISION` y confirmar.
  - Repetir con un artículo de otra alícuota y verificar el `BSAlert` con el mensaje de alícuota.
  - Documentar los comprobantes usados.
- [ ] 4.3 Verificación manual (confirmación del desarrollador, con captura): después de dividir un renglón de un contabilizado, el asiento contable del comprobante y los listados de la DIOT muestran los artículos nuevos con el mismo IVA total.

## Workflow follow-up

- Archivar el change con `jkmate-archive` y subir la migración de los tres SPs a ClienteFlutterMigraciones.
