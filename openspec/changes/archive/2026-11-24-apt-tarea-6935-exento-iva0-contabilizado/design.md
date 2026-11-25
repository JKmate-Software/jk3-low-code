# Design

## Context

- El cambio de artículo del formulario usa este circuito: `PROC_SET_CAMBIO_ART_RENG_PROV` previsualiza y `PROC_UPD_CAMBIO_ART_RENG_PROV` graba. Los dos calculan con `PRV_CALC_CAMBIO_ART_PROV`, que reusa `PRV_CALC_DIV_RENGLON_PROV` con `P_MIN_DESTINOS` 1. Ahí se validan el renglón, la misma `COD_CUENTA_COMPRA` en un contabilizado y el centro de costo.
- Cómo se distingue la condición en `JKMT_TOTAL_IMP_ART_PROV_INV`:
  - Un artículo 'Exento' devuelve todo en `EXENTO`, sin alícuota.
  - Un 'Gravado' con alícuota de compra 102 (tipo 55) para el proveedor devuelve `COD_ALICUOTA` 102 e `IVA` 0. El monto va a `NETO`.
- El asiento no depende de la condición. `GENERAR_ASIENTO_PROV` arma la línea del renglón con `CP_DARTNET`/`CP_DCONNET` = `NETO + NO_GRAVADO + EXENTO` (change archivado `apt-asiento-prov-iva-no-computable`, D2). La fila de IVA 0% tiene `IMPORTE` 0.
- `DET_COMPROBANTES_PROV_ALICUOTAS.ORDEN_DETALLE` no tiene FK. `DET_COMPRO_PROV_ALI_COND_CC` cuelga de la fila de alícuota (`COD_COMPROBANTE_PROVEEDOR` + `ORDEN`), no del renglón.
- Datos de tepic-prod sobre renglones de artículos con alícuota 102 e `IVA` 0: 544 tienen fila 102, 2 tienen una fila de otra alícuota (97) y 50 no tienen ninguna.
- En `COMPROBANTES_PROVEEDORES`, `NETO` y `EXENTO` son columnas comunes. `TOTAL` es `COMPUTED BY`. La tabla solo tiene triggers BEFORE INSERT.

## Goals / Non-Goals

**Goals:**
- Una sola definición del par Exento ↔ IVA 0%, en `PRV_CALC_CAMBIO_ART_PROV`, que sirva igual para la previsualización y para la grabación.
- Que el renglón y sus filas de alícuota queden coherentes para la DIOT sin tocar el asiento.

**Non-Goals:**
- Cambiar `PRV_CALC_DIV_RENGLON_PROV`, `JKMT_TOTAL_IMP_ART_PROV_INV` o la división.
- Reparar las filas de alícuota huérfanas que ya existen.

## Decisions

### D1. El par se detecta en `PRV_CALC_CAMBIO_ART_PROV`, antes de la comparación de alícuota
La detección corre en la rama de contabilizado, después de las validaciones de `PRV_CALC_DIV_RENGLON_PROV` (cuenta, dependencias, centro de costo). El renglón tiene que cumplir:
- `IVA`, `IMPUESTO`, `NO_GRAVADO` y percepciones en 0, con `TOTAL` > 0;
- ninguna fila de alícuota distinta de la 102.

Con eso, se llama a `JKMT_TOTAL_IMP_ART_PROV_INV(artículo nuevo, TOTAL, proveedor, fecha)` y se clasifica:
- **Hacia 0%**: `EXENTO = TOTAL` y `NETO` 0. El artículo nuevo devuelve una sola alícuota, la 102, con `IVA`, `IMPUESTO`, `EXENTO` y `NO_GRAVADO` en 0.
- **Hacia exento**: `NETO = TOTAL` y `EXENTO` 0. El renglón tiene fila 102 o su artículo tiene alícuota de compra 102 para el proveedor; así un 'Gravado' sin alícuota no cuenta como 0%. El artículo nuevo devuelve todo en `EXENTO`, con diferencia de hasta 0,01.

Si es el par, devuelve los importes del original con el monto pasado de una columna a la otra, sin ejecutar la comparación de alícuota. Si no lo es, el flujo actual sigue igual: compara la alícuota con base gravable y, sin base gravable, conserva los importes.

Para que `PROC_UPD_CAMBIO_ART_RENG_PROV` sepa qué hacer con las alícuotas sin repetir la detección, el SP agrega al final la salida `TIPO_RECLASIF` (`SMALLINT`): 0 sin reclasificación, 1 hacia 0% y 2 hacia exento. Es un campo de resultado nuevo, de riesgo BAJO. El webservice `PROC_SET_CAMBIO_ART_RENG_PROV` no lo ve porque `PROC_SET_CAMBIO_ART_RENG_PROV` no lo devuelve.

*Alternativas descartadas*:
- Detectarlo en `PRV_CALC_DIV_RENGLON_PROV`: cambiaría también la división.
- Repetir la detección en el UPD: dos definiciones que se pueden desincronizar.

### D2. Filas de alícuota en `PROC_UPD_CAMBIO_ART_RENG_PROV` (solo contabilizado)
El UPD trabaja después de insertar el renglón nuevo y antes de borrar el original:
- **`TIPO_RECLASIF` 1**: inserta la fila 102 con estos valores, como la 6831 (`apt-tarea-6831-diot-comprobante-construccion`, D6):
  - `ORDEN` = máximo de alícuotas del comprobante + 1, `ORDEN_DETALLE` = renglón nuevo;
  - `COD_ALICUOTA` 102, `COD_TIPO_ALICUOTA` 55, `IMPORTE` 0, `ES_IVA` 1, `ES_PERCEPCION` 0;
  - cuentas de traslado nulas, `DETALLE` 'IVA 0% T6935'.
- **`TIPO_RECLASIF` 2**: borra las filas 102 del renglón original. Sus `DET_COMPRO_PROV_ALI_COND_CC` se van por la cascada de `FK_DET_COMPPRV_ALI_COND_CC2`.
- **`TIPO_RECLASIF` 0**: `UPDATE ... SET ORDEN_DETALLE = <renglón nuevo>` sobre las filas del renglón original. Sus condicionales siguen colgando del mismo `ORDEN` de alícuota, así que no hay que copiarlas. Con un solo destino no hay prorrateo, a diferencia de la división.

Si el renglón 0% no tenía fila 102 (hay 50 casos así en tepic-prod), el borrado no hace nada: no es un error.

### D3. Cabecera ajustada por diferencia, no recalculada
En las reclasificaciones 1 y 2, el UPD ajusta la cabecera por la diferencia: `NETO = NETO + d` y `EXENTO = EXENTO - d`, con `d = TOTAL` hacia 0% y `d = -TOTAL` hacia exento.
*Alternativa descartada*: recalcular la cabecera como suma del detalle, como hizo la 6831. Pisaría los montos que aportan los conceptos (`GRIDCONCEPTOS`) y cualquier diferencia previa entre cabecera y detalle que no tiene nada que ver con este cambio.

### D4. Sin cambios en el formulario
`calcularCambioArticulo` y `confirmarCambioArticulo` ya muestran la fila y el `MENSAJE_ERROR` que devuelve la base. `GRILLA_CAMBIO_ARTICULO` ya tiene las columnas `NETO` y `EXENTO`.

### D5. Firma de los SPs
- `PROC_UPD_CAMBIO_ART_RENG_PROV` mantiene su firma.
- `PRV_CALC_CAMBIO_ART_PROV` agrega una salida al final. Es privado y sus dos llamadores leen por nombre de columna.
- Los parámetros siguen sin `DEFAULT` (SQLHammer los borra).

## Risks / Trade-offs

- [Un renglón con `EXENTO` y `NETO` mezclados no forma el par] → Es intencional: solo se reclasifican renglones puros, y el resto sigue con la regla vigente.
- [Las 2 filas de alícuota 97 en renglones de artículos 102 bloquean el par en esos renglones] → Por la regla "sin filas de alícuota distintas de 102", que es lo conservador.
- [`TIPO_RECLASIF` nueva podría romper un `SELECT *` sobre `PRV_CALC_CAMBIO_ART_PROV`] → Solo lo llaman `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`, con `SELECT` por columna (verificado en el código y con `RDB$DEPENDENCIES` en la task de rollback).
- [Producción] → Los dos SPs ya están en tepic-prod con la versión de la 6892. La migración de este change pisa esa versión y requiere que los SPs de la 6892 estén aplicados.

## Migration Plan

1. Respaldo del DDL actual de los dos SPs en `rollback/`.
2. Aplicar `01` (`PRV_CALC_CAMBIO_ART_PROV`) y después `02` (`PROC_UPD_CAMBIO_ART_RENG_PROV`), que lee `TIPO_RECLASIF`.
3. Rollback: aplicar los respaldos en orden inverso (`02` y después `01`).
