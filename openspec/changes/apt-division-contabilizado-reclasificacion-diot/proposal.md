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
- **Condicionales trasladadas en un contabilizado.** Las filas de `DET_COMPRO_PROV_COND_CC` (cualquier `ORIGEN`) y de `DET_COMPRO_PROV_ALI_COND_CC` del renglón original se copian a cada renglón nuevo, con el mismo `COD_CONDICIONAL` y `ORIGEN` y el `IMPORTE_REFERENCIA` prorrateado. Después se borran las del original: `DET_COMPRO_PROV_COND_CC` se va por la cascada, y `DET_COMPRO_PROV_ALI_COND_CC`, que no tiene FK, se borra explícitamente.
- **Asiento de módulo y asiento contable**: no se tocan en un contabilizado (sin cambios).
- **Comprobante no contabilizado**: sin cambios.

## Capabilities

### New Capabilities
<!-- ninguna -->

### Modified Capabilities
- `modificarComprobantesProveedores/division-renglon-articulo`:
  - "Bloqueo de renglones con dependencias" y "Comprobante contabilizado" dejan de bloquear por condicionales de centro de costo.
  - "Cálculo de neto e impuestos por artículo destino" y "Reparto proporcional de conceptos no gravados y percepciones" pasan a aplicarse solo a los no contabilizados.
  - Se agregan tres requisitos para los contabilizados: misma alícuota, importes prorrateados y traslado de condicionales.

## Impact

- **Código / formulario**: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/`, sin cambios. El JS (`FORM_SCRIPTS.js`: `PROC_GET_CALC_DIV_RENG_PROV`, `PROC_INS_DIV_RENGLON_PROV`) ya muestra `MENSAJE_ERROR` y los importes que devuelve la base.
- **Tools MCP (estructura)**: ninguna. No hay controles, columnas, eventos ni webservices nuevos, y las firmas no cambian.
- **BD**: sin cambios de esquema. Se modifican tres SPs existentes con `CREATE OR ALTER`, misma firma y respaldo en `rollback/`:
  - `PRV_VAL_RENG_ORIG_DIV_PROV`: deja de bloquear por `DET_COMPRO_PROV_COND_CC`.
  - `PRV_CALC_DIV_RENGLON_PROV`: en un contabilizado, misma alícuota e importes prorrateados.
  - `PROC_INS_DIV_RENGLON_PROV`: en un contabilizado, copia las condicionales a los renglones nuevos y borra las de alícuota del original.
- **Consumidores (`JKMT_DONDE_SE_USA` y `RDB$DEPENDENCIES`)**:
  - `abm/modificarComprobantesProveedores` (riesgo MEDIO): webservice `PROC_INS_DIV_RENGLON_PROV`, misma firma y lógica interna nueva.
  - `abm/modificarComprobantesProveedores` (riesgo MEDIO): webservices `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_SEMI_DIV_RENG_PROV`, a través de los privados. Misma firma; cambian los mensajes y los importes de la previsualización en un contabilizado.
  - Cambio de artículo (riesgo MEDIO): `PRV_CALC_CAMBIO_ART_PROV` llama a `PRV_CALC_DIV_RENGLON_PROV` con `P_MIN_DESTINOS` 1. Con un solo destino, el prorrateo devuelve los importes del original y la regla de alícuota es la misma que ya aplica, así que el comportamiento no debería cambiar. Se verifica.
  - `PRV_VAL_RENG_ORIG_DIV_PROV` y `PRV_CALC_DIV_RENGLON_PROV` no tienen consumidores fuera de los SPs de este circuito.
- **Dependencias**: ninguna nueva en `dependencias.json`.
- **Fuera de alcance**:
  - Las filas de `DET_COMPRO_PROV_ALI_COND_CC` que la división (no contabilizada) y el cambio de artículo dejan huérfanas hoy (hay 18 en DESARROLLO).
  - Regenerar asientos.
