**Tarea JKmate:** #6892 -- Permitir cambiar el Centro de Costo al dividir renglón o cambiar artículo en modificarComprobantesProveedores

# Proposal

## Why

La división de renglón de `abm/modificarComprobantesProveedores` se usa para reclasificar artículos y así ajustar la información de la DIOT. Esa reclasificación no tiene que tocar la contabilidad. Hoy, en un comprobante contabilizado, `PRV_VAL_RENG_ORIG_DIV_PROV` bloquea el renglón si tiene condicionales de centro de costo (`DET_COMPRO_PROV_COND_CC`), y los tienen casi todos los contabilizados (5632 de 5649 en DESARROLLO). La 6892 lo dejó así a propósito (*Non-Goal*), así que en la práctica la división no se puede usar en los contabilizados.

Además, en un contabilizado sin condicionales, la división recalcula NETO e IVA con la alícuota de cada destino: puede cambiar la composición de impuestos del detalle sin que cambie el asiento.

Si el usuario quiere cambiar la contabilidad, el camino sigue siendo borrar el asiento, modificar el comprobante y volver a generar el asiento.

## What Changes

- **Las condicionales de centro de costo dejan de bloquear la división en un contabilizado.** Las demás dependencias (sectores, relaciones de costos, cotizaciones, circuito, stock, descuentos y recargos) siguen bloqueando.
- **Misma alícuota en un contabilizado.** Además de la misma `COD_CUENTA_COMPRA` (regla vigente), cada artículo destino tiene que dar, sobre la base gravable del renglón original, el mismo IVA e impuesto que el renglón tiene grabados (tolerancia 0,01), sin quedar exento ni no gravado. Es la misma regla que el cambio de artículo (6892).
- **Importes prorrateados en un contabilizado.** Los importes del renglón original (`IVA`, `IMPUESTO`, `NO_GRAVADO`, `EXENTO` y percepciones) se reparten por `Tᵢ / T` en lugar de recalcularse. El último destino absorbe el redondeo, y el neto cierra cada renglón contra su total. Así, la suma de cada importe de los renglones nuevos es exactamente la del original. **BREAKING** de comportamiento: un contabilizado sin condicionales que hoy acepta destinos de otra alícuota (y recalcula el IVA) pasa a rechazarlos.
- **Centro de costo fijo**: sin cambios. En un contabilizado ya se fuerza el del original.
- **Alícuotas y condicionales trasladadas en un contabilizado.** Las filas de `DET_COMPRO_PROV_COND_CC` (cualquier `ORIGEN`) del renglón original se copian a cada renglón nuevo, con el mismo `COD_CONDICIONAL` y `ORIGEN` y el `IMPORTE_REFERENCIA` prorrateado. Las filas de `DET_COMPROBANTES_PROV_ALICUOTAS` del renglón (`ORDEN_DETALLE`) se reparten en una por renglón nuevo con el `IMPORTE` prorrateado, y cada una lleva copias prorrateadas de sus `DET_COMPRO_PROV_ALI_COND_CC`: así la DIOT sigue encontrando tipo de IVA y retenciones por renglón. Después se borran las del original; todas se van por cascada (del renglón o de la fila de alícuota).
- **Asiento de módulo y asiento contable**: no se tocan en un contabilizado (sin cambios).
- **Comprobante no contabilizado**: sin cambios.
- **Impresión desde el formulario** (pedido del desarrollador, 2026-11-21, para los contadores). Tres botones al lado de "Ver / Agregar Archivos":
  - Imprimir el comprobante, con el formato que resuelve `PROC_GET_FORMATO_COMPROBANTE` (igual que `ver_comprobantes_proveedores`).
  - Imprimir el asiento de módulo (`reporteAsientoModulos`).
  - Imprimir el asiento contable de la tabla `ASIENTOS` (`crAsientosContablesModulos`).

  Los dos de asiento quedan deshabilitados si el comprobante no tiene ese asiento. Los códigos de asiento salen de `PROC_GET_COMP_PROV_COM_X_COD`, que gana dos salidas al final.

## Capabilities

### New Capabilities
- `modificarComprobantesProveedores/impresion-comprobante-asientos`: botones para imprimir el comprobante, su asiento de módulo y su asiento contable, habilitados según existan.

### Modified Capabilities
- `modificarComprobantesProveedores/division-renglon-articulo`:
  - "Bloqueo de renglones con dependencias" y "Comprobante contabilizado" dejan de bloquear por condicionales de centro de costo.
  - "Cálculo de neto e impuestos por artículo destino" y "Reparto proporcional de conceptos no gravados y percepciones" pasan a aplicarse solo a los no contabilizados.
  - Se agregan tres requisitos para los contabilizados: misma alícuota, importes prorrateados y traslado de condicionales.

## Impact

- **Código / formulario**: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/`.
  - División: sin cambios. El JS (`FORM_SCRIPTS.js`: `PROC_GET_CALC_DIV_RENG_PROV`, `PROC_INS_DIV_RENGLON_PROV`) ya muestra `MENSAJE_ERROR` y los importes que devuelve la base.
  - Impresión: función `actualizarBotonesImpresion` en `FORM_SCRIPTS.js` y deshabilitado inicial en `FORM_ONLOAD.js`.
- **Tools MCP (estructura)**, solo para la impresión:
  - Tres controles BUTTON en `CONTROL_FORM_111122733`, después de `btnArchivos`, con `RESPONSIVE` `col-md-2`: `btnImprimirComprobante`, `btnImprimirAsientoModulo` y `btnImprimirAsiento`.
  - Un evento `click` por botón.
  - Se linkean el webservice `PROC_GET_FORMATO_COMPROBANTE` y los reportes `reporteAsientoModulos` y `crAsientosContablesModulos`. El reporte del comprobante no se linkea: lo elige `PROC_GET_FORMATO_COMPROBANTE` en el momento (por defecto `FacturaProv`).
- **BD**: sin cambios de esquema. Se modifican SPs existentes con `CREATE OR ALTER` y respaldo en `rollback/`:
  - `PROC_GET_COMP_PROV_COM_X_COD` (script 05): agrega al final las salidas `COD_ASIENTO_MODULO` y `COD_ASIENTO_CONTABLE`. La entrada no cambia. Lo consumen el webservice `PROC_GET_COMP_PROV_COM_X_COD` (`abm/modificarComprobantesProveedores`) y `getCompProvXCod` (`abm/no_usar_modificar_comprobantes_proveedores`), los dos con `SELECT *`, y no tiene dependencias en la base: riesgo BAJO.

  Los tres de la división, con la misma firma:
  - `PRV_VAL_RENG_ORIG_DIV_PROV`: deja de bloquear por `DET_COMPRO_PROV_COND_CC`.
  - `PRV_CALC_DIV_RENGLON_PROV`: en un contabilizado, misma alícuota e importes prorrateados.
  - `PROC_INS_DIV_RENGLON_PROV`: en un contabilizado, copia las condicionales a los renglones nuevos y reparte sus filas de alícuotas (con sus condicionales). Script 03 (aplicado) más el 04, que corrige el traslado de alícuotas del 03.
- **Consumidores (`JKMT_DONDE_SE_USA` y `RDB$DEPENDENCIES`)**:
  - `abm/modificarComprobantesProveedores` (riesgo MEDIO): webservice `PROC_INS_DIV_RENGLON_PROV`, misma firma y lógica interna nueva.
  - `abm/modificarComprobantesProveedores` (riesgo MEDIO): webservices `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_SEMI_DIV_RENG_PROV`, a través de los privados. Misma firma; cambian los mensajes y los importes de la previsualización en un contabilizado.
  - Cambio de artículo (riesgo MEDIO): `PRV_CALC_CAMBIO_ART_PROV` llama a `PRV_CALC_DIV_RENGLON_PROV` con `P_MIN_DESTINOS` 1. Con un solo destino, el prorrateo devuelve los importes del original y la regla de alícuota es la misma que ya aplica, así que el comportamiento no debería cambiar. Se verifica.
  - `PRV_VAL_RENG_ORIG_DIV_PROV` y `PRV_CALC_DIV_RENGLON_PROV` no tienen consumidores fuera de los SPs de este circuito.
- **Dependencias**: se linkean el webservice `PROC_GET_FORMATO_COMPROBANTE` y los reportes `reporteAsientoModulos` y `crAsientosContablesModulos`.
- **Fuera de alcance**:
  - Las filas de `DET_COMPROBANTES_PROV_ALICUOTAS` que la división no contabilizada deja con `ORDEN_DETALLE` huérfano (9 en DESARROLLO): ahí el IVA se recalcula con otra alícuota y la fila se regenera al grabar el comprobante.
  - Regenerar asientos.
