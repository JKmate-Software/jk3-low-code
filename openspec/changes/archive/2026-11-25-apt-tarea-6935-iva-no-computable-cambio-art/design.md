# Design

## Context

- Circuito vigente (ver change archivado `apt-tarea-6935-exento-iva0-contabilizado`, design D1-D5): `PROC_SET_CAMBIO_ART_RENG_PROV` previsualiza y `PROC_UPD_CAMBIO_ART_RENG_PROV` graba; los dos calculan con `PRV_CALC_CAMBIO_ART_PROV`, que reusa `PRV_CALC_DIV_RENGLON_PROV` (valida renglón, misma `COD_CUENTA_COMPRA` en un contabilizado y centro de costo) y devuelve `TIPO_RECLASIF` (0 sin reclasificación, 1 hacia 0%, 2 hacia exento).
- Asiento de un tipo con `IVA_NO_COMPUTABLE = 1` (spec `comprobantes_proveedores/asiento-iva-no-computable`): la línea del renglón va a la cuenta de compra por `NETO + NO_GRAVADO + EXENTO` + filas `ES_IVA = 1` del renglón, es decir `TOTAL - PERCEPCION_IVA - PERCEPCION_IMPUESTO - IMPUESTO`. Las filas `ES_IVA = 0` (retenciones, percepciones) van en renglones propios.
- `JKMT_TOTAL_IMP_ART_PROV_INV(artículo, monto, proveedor, fecha)` devuelve una fila por alícuota con `COD_TIPO_ALICUOTA`, `COD_ALICUOTA`, `DESCRIPCION_ALICUOTA`, `IVA`, `IMPUESTO`, `ES_IVA`, `NO_GRAVADO`, `EXENTO`, `PERCEP_IVA`, `PERCEP_IMPUESTO`, `ES_PERCEPCION`.
- tepic-prod, renglones de artículo de tipos no computables: 234, ninguno con `IMPUESTO`, 12 con percepciones (retenciones, filas `ES_IVA = 0`/`ES_PERCEPCION = 1`), 140 con `IVA`, 2 con `EXENTO`. DESARROLLO no tiene ningún tipo con la marca.

## Goals / Non-Goals

**Goals:**
- Una sola definición del cálculo por alícuota del artículo nuevo, usada igual en la previsualización y en la grabación.
- Asiento idéntico por construcción: la cuenta, el `TOTAL`, las percepciones y la suma neteada del renglón no cambian.

**Non-Goals:**
- Regenerar o tocar `ASIENTOS_MODULOS`/`IMPUTACIONES_DET_MOD` o el asiento contable.
- Recalcular retenciones/percepciones con el artículo nuevo.
- Cambiar `JKMT_TOTAL_IMP_ART_PROV_INV` o la división. `PRV_CALC_DIV_RENGLON_PROV` solo se toca para omitir su chequeo de misma alícuota en el cambio de artículo de un tipo no computable (D6).

## Decisions

### D1. Privado nuevo `PRV_ALI_CAMBIO_ART_PROV` con el cálculo por alícuota
Entrada: comprobante y renglón (lee artículo nuevo del staging, proveedor, fecha, `TOTAL` y percepciones del original). Calcula `V_BASE = TOTAL - PERCEPCION_IVA - PERCEPCION_IMPUESTO` y devuelve una fila por fila de `JKMT_TOTAL_IMP_ART_PROV_INV(artículo nuevo, V_BASE, ...)` con `IVA` redondeado a 2, más `EXENTO`, `NO_GRAVADO`, `IMPUESTO` y percepciones, y `COD_ALICUOTA`, `COD_TIPO_ALICUOTA`, `DESCRIPCION_ALICUOTA`, `ES_IVA`, `ES_PERCEPCION`.
- `PRV_CALC_CAMBIO_ART_PROV` lo agrega para la previsualización; `PROC_UPD_CAMBIO_ART_RENG_PROV` lo recorre para insertar las filas `ES_IVA = 1`. Mismo redondeo en ambos (suma de `IVA` redondeado por fila).
- *Alternativa descartada*: repetir la llamada a `JKMT_TOTAL_IMP_ART_PROV_INV` y el redondeo en los dos SPs (dos definiciones que se pueden desincronizar, como ya se evitó en la 6935 con `TIPO_RECLASIF`).
- Nombre: 23 caracteres.

### D2. Rama IVA no computable en `PRV_CALC_CAMBIO_ART_PROV`, antes del par
En la rama de contabilizado, después de las validaciones de `PRV_CALC_DIV_RENGLON_PROV` (incluida la misma cuenta), si `TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE = 1` para el tipo del comprobante:
1. Rechaza si el original tiene `IMPUESTO <> 0`, o si el cálculo de D1 da `IMPUESTO` o percepciones distintos de 0 (cambiarían renglones del asiento que no se netean). Mensaje: "El comprobante está contabilizado y el artículo X tiene impuestos o percepciones que cambiarían el asiento contable."
2. Rechaza si el cálculo no da ninguna alícuota ni exento/no gravado (mismo mensaje de "no tiene alícuota de compra" que la división; cubre el renglón todo exento, donde `PRV_CALC_DIV_RENGLON_PROV` no lo valida).
3. Si `V_BASE <= 0` (renglón todo percepción), conserva los importes del original con `TIPO_RECLASIF` 0 (no hay nada que repartir).
4. Si no: `IVA` = suma de `IVA` de filas `ES_IVA = 1`, `EXENTO`/`NO_GRAVADO` = sumas redondeadas a 2, `IMPUESTO` 0, percepciones y `TOTAL` del original, `NETO = V_BASE - IVA - EXENTO - NO_GRAVADO` (absorbe el redondeo), `IMPORTE = ROUND((NETO + NO_GRAVADO + EXENTO) / CANTIDAD, 3)` y `TIPO_RECLASIF` 3.

La rama no compara alícuotas ni evalúa el par: el recálculo ya cubre Exento ↔ IVA 0% (da `NETO` con fila 102 o todo `EXENTO`). Para tipos sin la marca el flujo queda igual.
*Alternativa descartada*: conservar los importes del original (descartada por el desarrollador: el renglón tiene que reflejar la configuración del artículo nuevo para la DIOT).

### D3. Filas de alícuota en `PROC_UPD_CAMBIO_ART_RENG_PROV` con `TIPO_RECLASIF` 3
Después de insertar el renglón nuevo y del traslado general (`UPDATE ... ORDEN_DETALLE = <nuevo>` de todas las filas del original, que ya hace hoy):
- Borra las filas `ES_IVA = 1` vinculadas al renglón nuevo. Sus `DET_COMPRO_PROV_ALI_COND_CC` se van por la cascada de `FK_DET_COMPPRV_ALI_COND_CC2`; en un tipo no computable el IVA no tiene cuenta propia en el asiento, así que esas condicionales no se usan.
- Inserta una fila por cada fila `ES_IVA = 1` de `PRV_ALI_CAMBIO_ART_PROV`: `ORDEN` = máximo del comprobante + 1 (secuencial), `ORDEN_DETALLE` = renglón nuevo, `COD_ALICUOTA`, `COD_TIPO_ALICUOTA`, `IMPORTE` = `IVA` redondeado, `DETALLE` = `DESCRIPCION_ALICUOTA`, `ES_IVA` 1, `ES_PERCEPCION` 0, cuentas de traslado nulas (las completa `PRV_ACT_CTAS_PROV_ALI` en el borrador de la DIOT; el traslado de IVA excluye estos tipos).
- Las filas `ES_IVA = 0` quedan trasladadas sin cambios.

### D4. Cabecera ajustada por diferencia
Con `TIPO_RECLASIF` 3, `COMPROBANTES_PROVEEDORES` suma a `NETO`, `IVA`, `EXENTO` y `NO_GRAVADO` la diferencia (nuevo − original) de cada columna. Las cuatro diferencias suman 0, así que `TOTAL` (`COMPUTED BY`) no cambia. Mismo criterio que D3 de la 6935: no recalcular desde el detalle para no pisar conceptos ni diferencias previas.

### D5. Firmas
- `PRV_CALC_CAMBIO_ART_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV` mantienen su firma; `TIPO_RECLASIF` suma el valor 3.
- `PRV_ALI_CAMBIO_ART_PROV` es nuevo; parámetros sin `DEFAULT` (SQLHammer los borra).
- Sin `WHEN ... DO`: las validaciones devuelven `MENSAJE_ERROR` y los errores de la base se propagan.

### D6. `PRV_CALC_DIV_RENGLON_PROV` omite la misma alícuota en el caso no computable
Hallado al probar 3.2: el paso 5a de `PRV_CALC_DIV_RENGLON_PROV` exige la misma alícuota en todo contabilizado con base gravable, y `PRV_CALC_CAMBIO_ART_PROV` sale ante su `MENSAJE_ERROR`, así que la rama de D2 nunca se alcanzaba. Se omite el paso 5a cuando `P_MIN_DESTINOS = 1` (solo lo usa el cambio de artículo; la división pasa 2) y el tipo del comprobante tiene `IVA_NO_COMPUTABLE = 1`. Misma firma; la división y los tipos sin la marca quedan igual.
- *Alternativas descartadas*: un parámetro nuevo para omitir el chequeo (cambia la firma y obliga a adaptar los 3 llamadores, incluida la división); ignorar en `PRV_CALC_CAMBIO_ART_PROV` ese mensaje puntual (depende del texto).

## Risks / Trade-offs

- [El recálculo del artículo nuevo puede devolver filas de percepción en cero aunque el proveedor tenga alícuotas de percepción] → Solo se rechaza si el importe de percepción es distinto de 0; las filas en cero se ignoran.
- [Retenciones calculadas sobre un neto que ahora cambia] → Se conservan las del original a propósito: son las del asiento vigente. Queda fuera de alcance (Non-Goals).
- [DESARROLLO no tiene tipos con la marca] → Se marca temporalmente un tipo con un script de `datos-prueba/` y se revierte al terminar.
- [Orden de migración] → Requiere los SPs de la 6935 anterior (`TIPO_RECLASIF`) en el destino.

## Migration Plan

1. Respaldos en `rollback/` de `PRV_CALC_CAMBIO_ART_PROV`, `PROC_UPD_CAMBIO_ART_RENG_PROV` y `PRV_CALC_DIV_RENGLON_PROV`.
2. Aplicar `01` (crea `PRV_ALI_CAMBIO_ART_PROV`), `02` (`PRV_CALC_CAMBIO_ART_PROV`), `03` (`PROC_UPD_CAMBIO_ART_RENG_PROV`) y `04` (`PRV_CALC_DIV_RENGLON_PROV`).
3. Rollback: restaurar `04`, después `03` y `02`, y por último `DROP PROCEDURE PRV_ALI_CAMBIO_ART_PROV`.
