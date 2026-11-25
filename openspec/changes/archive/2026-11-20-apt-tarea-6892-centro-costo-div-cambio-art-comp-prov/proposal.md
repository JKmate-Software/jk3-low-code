**Tarea JKmate:** #6892 -- Permitir cambiar el Centro de Costo al dividir renglón o cambiar artículo en modificarComprobantesProveedores

# Proposal

## Why

La división de renglón (tarea 6854) y el cambio de artículo (tarea 6886) siempre copian el `COD_CENTRO_COSTO` del renglón original a las líneas nuevas. Por eso no sirven cuando el gasto tiene que imputarse a otro centro de costo. Además, hoy exigen la misma cuenta de compra siempre que el comprobante tenga asiento de módulo, aunque ese asiento todavía no se haya pasado a la contabilidad. Ese caso se puede corregir sin riesgo si el asiento de módulo se descarta.

## What Changes

- **Contabilizado**: un comprobante de proveedor está contabilizado si tiene una fila en `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` no nulo. La división y el cambio de artículo se siguen permitiendo, esté contabilizado o no, salvo el bloqueo por condicionales de centro de costo del bullet siguiente.
- **Condicionales de centro de costo del renglón** (`DET_COMPRO_PROV_COND_CC`): son un dato derivado del asiento de módulo (`GENERAR_ASIENTO_PROV` → `PROC_ACT_CONDICIONAL_COMP_PROV` las borra y regenera para todo el comprobante). Si el comprobante **no está contabilizado**, un renglón con esas filas se puede dividir o cambiar de artículo; las filas del renglón original se borran por la FK en cascada al reemplazarlo y se regeneran con el asiento. Si **está contabilizado**, siguen bloqueando, como hoy. Consecuencia: en DESARROLLO, 5632 de 5649 comprobantes contabilizados las tienen, así que la división de un contabilizado queda limitada a los que no las tienen. Hoy las tienen los 39 comprobantes con asiento sin contabilizar, y por eso el resto de este change no los alcanzaba.
- **Sin parámetros con `DEFAULT`** en los SPs (el editor SQLHammer los elimina al guardar): `P_COD_CENTRO_COSTO` es obligatorio en `PROC_SET_SEMI_DIV_RENG_PROV` y `PROC_SET_CAMBIO_ART_RENG_PROV`, y `P_MIN_DESTINOS` de `PRV_CALC_DIV_RENGLON_PROV` deja de tener `DEFAULT 2` (sus llamadores lo pasan explícito).
- **Centro de costo de las líneas nuevas**:
  - Comprobante **no contabilizado**: se puede elegir cualquier centro de costo de `CENTROS_COSTOS` para cada artículo destino (división) o para el renglón nuevo (cambio de artículo). El selector viene precargado con el centro de costo del renglón original. Si no se elige, se usa el del original.
  - Comprobante **contabilizado**: el centro de costo queda el del renglón original. El selector se muestra deshabilitado y la base ignora cualquier valor recibido.
- **Cuenta de compra**: la regla "mismo `COD_CUENTA_COMPRA` que el original" pasa a aplicarse solo si el comprobante está contabilizado. Hoy se aplica siempre que exista `ASIENTOS_MODULOS` no anulado. **BREAKING** de comportamiento: un comprobante con asiento de módulo sin contabilizar ahora acepta artículos de otra cuenta.
- **Asiento de módulo**: al confirmar una división o un cambio de artículo sobre un comprobante no contabilizado, se borra **siempre** su `ASIENTOS_MODULOS`, con su detalle e imputaciones por centro de costo. Se borra aunque no cambien el centro de costo ni la cuenta, porque el reparto entre neto e IVA ya cambió. No se regenera: queda para el proceso habitual de generación de asientos de compras.
- **Grillas**: `GRILLA_DIVISION` y `GRILLA_CAMBIO_ARTICULO` muestran el centro de costo de cada línea.
- **División, manejo de errores**: `PROC_INS_DIV_RENGLON_PROV` deja de capturar errores de la base con `WHEN ANY`, según la convención Firebird. Un error inesperado al grabar se propaga y Firebird deshace todo.
- Sin control de período adicional: se mantiene `getPeriodosCerrados` en el JS.

## Capabilities

### New Capabilities
_Ninguna._

### Modified Capabilities
- `modificarComprobantesProveedores/division-renglon-articulo`: centro de costo por artículo destino, regla de cuenta solo si está contabilizado, condicionales de centro de costo que bloquean solo si está contabilizado, borrado del asiento de módulo y forma de informar una falla de la grabación.
- `modificarComprobantesProveedores/cambio-articulo-renglon`: centro de costo del renglón nuevo, regla de cuenta solo si está contabilizado, condicionales de centro de costo que bloquean solo si está contabilizado y borrado del asiento de módulo.

## Impact

- **Formulario**: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/`
  - Controles nuevos: `selDivCentroCosto` en `MODAL_DIVIDIR_RENGLON` y `selCambioCentroCosto` en `MODAL_CAMBIAR_ARTICULO`, ambos SELECT AJAX (17) con `DATASET` `PROC_GET_CENTROS_COSTOS`.
  - Columnas nuevas: `CENTRO_COSTO` en `GRILLA_DIVISION` y en `GRILLA_CAMBIO_ARTICULO`.
  - JS: funciones de la región "División de renglón de artículo" de `eventos/1111210261-FORM_SCRIPTS.js` (`abrirDivisionRenglon`, `agregarRenglonDivision`, `abrirCambioArticulo`, `calcularCambioArticulo`) y un evento `onSelectItem` nuevo para `selCambioCentroCosto`.
- **Tools MCP**: `crear_control`, `agregar_columna_grilla`, `crear_evento_control`, `agregar_parametro_webservice`, `compilar_y_previsualizar`.
- **BD** (scripts en `db-scripts/modificarComprobantesProveedores/pendientes/`):
  - Esquema: `SEMI_DET_DIV_RENGLONES_PROV` agrega `COD_CENTRO_COSTO INTEGER` (nulo permitido) con FK a `CENTROS_COSTOS`.
  - Nuevo: `PRV_GET_CONTAB_COMP_PROV` (indica si el comprobante está contabilizado).
  - Modificados: `PRV_VAL_RENG_ORIG_DIV_PROV`, `PRV_CALC_DIV_RENGLON_PROV`, `PRV_CALC_CAMBIO_ART_PROV`, `PROC_INS_SEMI_DIV_RENG_PROV`, `PROC_SET_SEMI_DIV_RENG_PROV`, `PROC_LIST_SEMI_DIV_RENG_PROV`, `PROC_GET_CALC_DIV_RENG_PROV`, `PROC_INS_DIV_RENGLON_PROV`, `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`.
  - Escribe sobre `ASIENTOS_MODULOS` y `DET_ASIENTOS_MOD_COND` (borrado). `DET_ASIENTOS_MODULOS` e `IMPUTACIONES_DET_MOD` se borran por cascada, y `DET_COMPRO_PROV_COND_CC` del renglón original también, por su FK en cascada a `DET_COMPROBANTES_PROVEEDORES`.
  - Orden de aplicación por los parámetros sin `DEFAULT`: los llamadores de `PRV_CALC_DIV_RENGLON_PROV` pasan `P_MIN_DESTINOS` antes de que se le quite el `DEFAULT`, y el `SSQL` de los dos webservices incluye `@P_COD_CENTRO_COSTO` antes de que el parámetro pase a obligatorio.
- **Consumidores de objetos modificados** (`JKMT_DONDE_SE_USA`):
  - `PROC_SET_SEMI_DIV_RENG_PROV` y `PROC_SET_CAMBIO_ART_RENG_PROV` (riesgo ALTO por tabla: agregan el parámetro de entrada `P_COD_CENTRO_COSTO`). Su único consumidor es `abm/modificarComprobantesProveedores` (`FORM_SCRIPTS`), que se adapta en este change.
  - `PROC_INS_SEMI_DIV_RENG_PROV`, `PROC_LIST_SEMI_DIV_RENG_PROV`, `PROC_GET_CALC_DIV_RENG_PROV`, `PRV_CALC_DIV_RENGLON_PROV` y `PRV_CALC_CAMBIO_ART_PROV` (riesgo BAJO: solo agregan campos de salida al final). Únicos consumidores: este formulario y los SPs de la división y el cambio.
  - `PROC_INS_DIV_RENGLON_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV` (riesgo MEDIO: misma firma, cambia la lógica). Único consumidor: este formulario.
  - `PRV_VAL_RENG_ORIG_DIV_PROV` (riesgo MEDIO: misma firma, cambia la lógica). Consumidores: `PROC_INS_SEMI_DIV_RENG_PROV` y `PRV_CALC_DIV_RENGLON_PROV`, ambos de este change.
  - `PRV_CALC_DIV_RENGLON_PROV` sin `DEFAULT` en `P_MIN_DESTINOS` (riesgo MEDIO: un llamador que no lo pase deja de compilar). Llamadores: `PROC_GET_CALC_DIV_RENG_PROV`, `PROC_INS_DIV_RENGLON_PROV` (se adaptan en este change) y `PRV_CALC_CAMBIO_ART_PROV` (ya pasa 1).
- **Dependencias**: sin webservices nuevos. A los webservices `PROC_SET_SEMI_DIV_RENG_PROV` y `PROC_SET_CAMBIO_ART_RENG_PROV` se les registra el parámetro nuevo. `PROC_GET_CENTROS_COSTOS` se usa como `DATASET` de un SELECT AJAX, no como webservice.
- **Fuera de alcance**: el número de comprobante con 4 segmentos (`0-0000-00T-2165`), que `cargarDatosNumeracion` corta y la búsqueda no encuentra. Va en otro change.
