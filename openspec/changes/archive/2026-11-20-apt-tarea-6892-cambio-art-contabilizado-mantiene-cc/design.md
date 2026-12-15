# Design

## Context

Estado vigente en DESARROLLO y en tepic-prod (leído de la base con `extract_ddl` el 2026-11-20):

- `PRV_VAL_RENG_ORIG_DIV_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN)` valida el renglón para la división y para el cambio de artículo. Bloquea por `DET_COMPRO_PROV_COND_CC` solo si `PRV_GET_CONTAB_COMP_PROV` = 1 (6892). Sus mensajes dicen siempre "no puede dividirse". Lo llaman `PROC_INS_SEMI_DIV_RENG_PROV` (al abrir cualquiera de los dos modales) y `PRV_CALC_DIV_RENGLON_PROV` (al calcular y al grabar).
- `PRV_CALC_DIV_RENGLON_PROV(..., P_MIN_DESTINOS)`: 2 para la división, 1 para el cambio. Lo llaman `PROC_GET_CALC_DIV_RENG_PROV` (2), `PROC_INS_DIV_RENGLON_PROV` (2) y `PRV_CALC_CAMBIO_ART_PROV` (1). Exige la misma `COD_CUENTA_COMPRA` si está contabilizado (paso 5) y recalcula NETO/IVA con `JKMT_TOTAL_IMP_ART_PROV_INV` (paso 6).
- `PRV_CALC_CAMBIO_ART_PROV` lo usan `PROC_SET_CAMBIO_ART_RENG_PROV` (previsualización) y `PROC_UPD_CAMBIO_ART_RENG_PROV` (grabación).
- `PROC_UPD_CAMBIO_ART_RENG_PROV` inserta el renglón nuevo en `MAX(ORDEN) + 1` y borra el original. La FK `FK_DET_COMPRO_PROV_COND_CC2` (`CASCADE` en borrado y actualización) se lleva las condicionales del original.
- `DET_COMPRO_PROV_COND_CC`: `COD_DET_COMP_PROV_CONDI_CC` (PK, trigger `CRE_DET_COMPRO_PROV_COND_CC`), `COD_COMPROBANTE_PROVEEDOR`, `ORDEN`, `COD_CONDICIONAL`, `IMPORTE_REFERENCIA`, `ORIGEN`.
- `JKMT_TOTAL_IMP_ART_PROV_INV(COD_ARTICULO, MONTO, COD_PROVEEDOR, FECHA_HASTA)` devuelve una fila por alícuota aplicable (`COD_TIPO_ALICUOTA`, `COD_ALICUOTA`, `IVA`, `IMPUESTO`, `EXENTO`, `NO_GRAVADO`...).
- Webservice `PROC_INS_SEMI_DIV_RENG_PROV`: `SELECT * FROM PROC_INS_SEMI_DIV_RENG_PROV(@P_COD_COMPROBANTE_PROVEEDOR, @P_ORDEN)`, usado por `abrirDivisionRenglon` y `abrirCambioArticulo` en `FORM_SCRIPTS.js`.

## Goals / Non-Goals

**Goals:**
- Cambio de artículo de un contabilizado sin tocar la contabilidad: mismo centro de costo, mismas condicionales, mismos importes, misma cuenta y misma alícuota.
- Que la división no cambie de comportamiento.

**Non-Goals:**
- Permitir dividir un renglón contabilizado con condicionales.
- Exigir la misma alícuota en la división de un contabilizado sin condicionales (sigue recalculando, como hoy).
- Cambiar el comportamiento de un comprobante no contabilizado.
- Actualizar el asiento de módulo o el contable.

## Decisions

### 1. `P_ES_CAMBIO_ART` en la validación del renglón
`PRV_VAL_RENG_ORIG_DIV_PROV` agrega `P_ES_CAMBIO_ART SMALLINT` al final, obligatorio (sin `DEFAULT`: SQLHammer los borra). Con 1, `DET_COMPRO_PROV_COND_CC` no bloquea nunca; con 0, bloquea si está contabilizado (como hoy). Las demás dependencias bloquean siempre. Los mensajes usan "no puede cambiarse de artículo" o "no puede dividirse" según el parámetro.

- `PRV_CALC_DIV_RENGLON_PROV` lo pasa como `IIF(P_MIN_DESTINOS = 1, 1, 0)`. `P_MIN_DESTINOS` = 1 es exactamente el cambio de artículo (único llamador con 1), y así no cambia la firma de un SP con tres llamadores.
- `PROC_INS_SEMI_DIV_RENG_PROV` agrega `P_ES_CAMBIO_ART SMALLINT` al final (obligatorio, nulo = 0) y lo pasa. El webservice registra el parámetro y lo agrega al `SSQL`; `abrirDivisionRenglon` manda 0 y `abrirCambioArticulo` 1.

Alternativa descartada: un SP de apertura propio para el cambio de artículo. Duplica la lógica del staging por un solo flag.

### 2. Misma alícuota e importes del original en `PRV_CALC_CAMBIO_ART_PROV`
Va en el privado del cambio (no en el de la división), después del cálculo de `PRV_CALC_DIV_RENGLON_PROV`, solo si `PRV_GET_CONTAB_COMP_PROV` = 1:
1. Base gravable del original = `TOTAL - NO_GRAVADO - EXENTO - PERCEPCION_IVA - PERCEPCION_IMPUESTO`. Si es > 0, se llama a `JKMT_TOTAL_IMP_ART_PROV_INV` con esa base, el proveedor y la `FECHA` del comprobante, para el artículo nuevo. Misma alícuota = `IVA` e `IMPUESTO` iguales a los **grabados en el renglón original** (diferencia de hasta 0,01 por redondeo) y `EXENTO`/`NO_GRAVADO` en 0. Si no, `MENSAJE_ERROR` = "El comprobante está contabilizado y el artículo X no tiene la misma alícuota que el renglón del artículo Y." y el resto de las salidas en NULL.
2. Con la misma alícuota (o sin base gravable), las salidas de importes (`NETO`, `IVA`, `IMPUESTO`, `NO_GRAVADO`, `EXENTO`, percepciones, `IMPORTE`) se reemplazan por las del renglón original. `TOTAL` ya coincide.

Así la previsualización (`PROC_SET_CAMBIO_ART_RENG_PROV`) y la grabación (`PROC_UPD_CAMBIO_ART_RENG_PROV`) usan la misma regla sin tocarse. La misma cuenta ya la exige el paso 5 de `PRV_CALC_DIV_RENGLON_PROV`.

Alternativa descartada (aplicada primero en el script 03 y reemplazada por el 06, 2026-11-20): comparar contra la configuración actual del artículo original (mismas filas `(COD_TIPO_ALICUOTA, COD_ALICUOTA)` de `JKMT_TOTAL_IMP_ART_PROV_INV` para ambos artículos). Falla cuando la configuración del original no coincide con lo grabado, que suele ser el motivo del cambio: en el caso real (7327), `EDIF-1056` está configurado Exento pero el renglón tiene IVA 38,90 grabado (32 de sus 34 renglones en DESARROLLO tienen IVA), y se rechazaba cualquier artículo de la cuenta 4994. La tolerancia de 0,01 evita los falsos rechazos por redondeo de la carga original.

### 3. Traslado de condicionales en `PROC_UPD_CAMBIO_ART_RENG_PROV`
Si `ES_CONTABILIZADO` = 1, después del `INSERT` del renglón nuevo y antes del `DELETE` del original:
`UPDATE DET_COMPRO_PROV_COND_CC SET ORDEN = :V_MAX_ORDEN + 1 WHERE COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR AND ORDEN = :P_ORDEN`.
Las filas conservan su PK, `COD_CONDICIONAL`, `IMPORTE_REFERENCIA` y `ORIGEN`; el `DELETE` del original ya no las alcanza. No contabilizado: sin cambios (cascada y borrado del asiento de módulo).

Alternativa descartada: `UPDATE` en el lugar del renglón original (mismo `ORDEN`). Cambia el patrón de reemplazo que comparten la división y el cambio, y la grabación de la 6886 ya está probada así.

### 4. Orden de aplicación
`PRV_VAL_RENG_ORIG_DIV_PROV` cambia de firma y tiene dos dependientes. Scripts en orden: 01 validación, 02 `PRV_CALC_DIV_RENGLON_PROV`, 03 `PRV_CALC_CAMBIO_ART_PROV`, 04 `PROC_INS_SEMI_DIV_RENG_PROV`, 05 `PROC_UPD_CAMBIO_ART_RENG_PROV`; después se verifica `RDB$VALID_BLR` de los cinco. Entre 04 y la actualización del webservice, abrir los modales falla en DESARROLLO (el `SSQL` pasa 2 parámetros): se actualiza el webservice inmediatamente después del grupo.

## Risks / Trade-offs

- [Firebird rechaza el `CREATE OR ALTER` de 01 por dependencias] → Se para, se consulta y se aplica el rollback de lo ya aplicado. Los respaldos quedan en `rollback/` antes de empezar.
- [Contabilizados sin condicionales con otra alícuota pierden el cambio] → Es el criterio pedido (BREAKING en proposal): el renglón tiene que seguir cuadrando con el asiento contable.
- [Las condicionales trasladadas pueden depender del artículo original (`PROC_ACT_COND_DET_COMP_PROV` las calcula por centro de costo, artículo o comprobante)] → Se conservan a propósito: corresponden al asiento contable vigente, que no cambia. Si se regenera el asiento, se recalculan.
- [Otra lógica que use `ORDEN` del renglón sin FK] → Mismo riesgo que ya acepta el reemplazo de la 6886; las tablas con FK al detalle están revisadas (`CUENTAS_SECTORES`, `RELACIONES_COSTOS` y cotizaciones siguen bloqueando).
- [Producción tiene los SPs de la 6892 sin el formulario] → Esta migración cambia la firma de `PROC_INS_SEMI_DIV_RENG_PROV`: tiene que subir junto con el webservice y el JS, y con la migración del formulario de la 6892.

## Migration Plan

1. Respaldar en `rollback/` los 5 SPs (`extract_ddl`), restaurando a mano cualquier `DEFAULT` que `extract_ddl` omita (no hay en estos 5).
2. Aplicar 01 a 05 en DESARROLLO y verificar `RDB$VALID_BLR`.
3. Actualizar el webservice `PROC_INS_SEMI_DIV_RENG_PROV` (parámetro y `SSQL`).
4. JS (`abrirDivisionRenglon` / `abrirCambioArticulo`), compilar y verificar.

Rollback: webservice sin `@P_ES_CAMBIO_ART`, JS anterior (`COD_MODIFICACION`), y los `rollback/` de 05 a 01 en orden inverso. Las condicionales ya trasladadas quedan en el renglón nuevo, que es donde corresponden.
