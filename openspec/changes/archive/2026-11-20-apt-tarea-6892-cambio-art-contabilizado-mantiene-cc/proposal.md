**Tarea JKmate:** #6892 -- Permitir cambiar el Centro de Costo al dividir renglón o cambiar artículo en modificarComprobantesProveedores

# Proposal

## Why

Con la 6892, un renglón con condicionales de centro de costo (`DET_COMPRO_PROV_COND_CC`) de un comprobante contabilizado no puede cambiarse de artículo: `PRV_VAL_RENG_ORIG_DIV_PROV` lo rechaza con "El renglón tiene dependencias...". Casi todos los comprobantes contabilizados tienen esas filas (5632 de 5649 en DESARROLLO), así que en la práctica el cambio de artículo quedó inutilizable para ellos. Caso real en producción: comprobante 0-0000-00T02165 (cod 7327, renglón 1, `EDIF-1056`, asiento contable 430695). El desarrollador definió que en un contabilizado el cambio de artículo se permite siempre que no altere la contabilidad: el centro de costo se mantiene y el artículo nuevo tiene la misma cuenta de compra y la misma alícuota.

## What Changes

- **Cambio de artículo en un comprobante contabilizado con condicionales de centro de costo**: deja de bloquearse. Las filas de `DET_COMPRO_PROV_COND_CC` del renglón original pasan al renglón nuevo (mismo `COD_CONDICIONAL`, `IMPORTE_REFERENCIA` y `ORIGEN`), en lugar de borrarse por la FK en cascada. El centro de costo del renglón y el asiento (de módulo y contable) quedan como están.
- **Misma alícuota en un contabilizado** (nuevo): además de la misma `COD_CUENTA_COMPRA` (regla vigente), el artículo nuevo, con su alícuota para el proveedor a la fecha del comprobante, debe dar sobre la base gravable del renglón el mismo IVA e impuesto que el renglón original tiene grabados (tolerancia 0,01), sin quedar exento ni no gravado. Se compara contra lo grabado y no contra la configuración actual del artículo original, que puede no coincidir (caso 7327: `EDIF-1056` configurado Exento con IVA grabado). Si no, se rechaza con un mensaje que nombra ambos artículos.
- **Importes en un contabilizado**: el renglón nuevo conserva exactamente los importes del original (`NETO`, `IVA`, `IMPUESTO`, `NO_GRAVADO`, `EXENTO`, percepciones e `IMPORTE`), en lugar de recalcularlos. El renglón sigue cuadrando con el asiento contable. **BREAKING** de comportamiento: hoy un contabilizado sin condicionales acepta un artículo de otra alícuota y recalcula `NETO`/`IVA`; ahora lo rechaza.
- **División de renglón**: sin cambios. Un contabilizado con condicionales sigue bloqueado.
- **Mensajes de la validación del renglón**: dicen "no puede cambiarse de artículo" cuando la operación es el cambio de artículo, en lugar de "no puede dividirse" (pendiente heredado de la 6886).
- **Comprobante no contabilizado**: sin cambios (condicionales y asiento de módulo se borran y se regeneran con el asiento).

## Capabilities

### New Capabilities
<!-- ninguna -->

### Modified Capabilities
- `modificarComprobantesProveedores/cambio-articulo-renglon`: el requisito "Condicionales de centro de costo en el cambio de artículo" pasa a permitir el cambio en un contabilizado, trasladando las condicionales al renglón nuevo; "Validaciones del artículo nuevo" suma la misma alícuota en un contabilizado; "Previsualización del cambio" y "Confirmación del cambio" fijan los importes del original en un contabilizado.

## Impact

- **Formulario**: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/eventos/1111210261-FORM_SCRIPTS.js` (`abrirDivisionRenglon` y `abrirCambioArticulo` mandan `P_ES_CAMBIO_ART`). Sin controles, columnas ni eventos nuevos.
- **Tools MCP**: `consultar_webservice_por_nombre`, `agregar_parametro_webservice` y `modificar_webservice` sobre el webservice `PROC_INS_SEMI_DIV_RENG_PROV`; `compilar_y_previsualizar` después de editar el JS.
- **BD** (sin cambios de esquema; 5 SPs existentes, `CREATE OR ALTER`, con respaldo en `rollback/`):
  - `PRV_VAL_RENG_ORIG_DIV_PROV`: nuevo parámetro `P_ES_CAMBIO_ART`.
  - `PRV_CALC_DIV_RENGLON_PROV`: pasa `P_ES_CAMBIO_ART` según `P_MIN_DESTINOS`.
  - `PRV_CALC_CAMBIO_ART_PROV`: misma alícuota e importes del original si está contabilizado.
  - `PROC_INS_SEMI_DIV_RENG_PROV`: nuevo parámetro `P_ES_CAMBIO_ART`.
  - `PROC_UPD_CAMBIO_ART_RENG_PROV`: traslada las condicionales al renglón nuevo si está contabilizado.
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `abm/modificarComprobantesProveedores` (riesgo **ALTO**): llama al webservice `PROC_INS_SEMI_DIV_RENG_PROV`, que agrega el parámetro de entrada `P_ES_CAMBIO_ART`. Se actualizan el webservice y el JS en este change.
  - `abm/modificarComprobantesProveedores` (riesgo MEDIO): webservice `PROC_UPD_CAMBIO_ART_RENG_PROV`, misma firma, lógica interna nueva.
  - `PRV_VAL_RENG_ORIG_DIV_PROV`, `PRV_CALC_DIV_RENGLON_PROV` y `PRV_CALC_CAMBIO_ART_PROV`: sin consumidores fuera de los SPs de este circuito (`RDB$DEPENDENCIES`: `PROC_INS_SEMI_DIV_RENG_PROV` y `PRV_CALC_DIV_RENGLON_PROV`).
- **Dependencias**: ninguna nueva en `dependencias.json`.
- **Producción**: los SPs de la 6892 ya están en tepic-prod pero el formulario no (la grilla no muestra `CENTRO_COSTO`). Esta migración tiene que viajar junto con la del formulario de la 6892.
