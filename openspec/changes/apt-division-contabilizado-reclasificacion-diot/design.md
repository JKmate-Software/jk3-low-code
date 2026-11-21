# Design

## Context

Estado vigente (después de la 6854, la 6886 y la 6892):

- `PRV_VAL_RENG_ORIG_DIV_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN, P_ES_CAMBIO_ART)` bloquea por `DET_COMPRO_PROV_COND_CC` cuando `P_ES_CAMBIO_ART = 0` y el comprobante está contabilizado (`PRV_GET_CONTAB_COMP_PROV`).
- `PRV_CALC_DIV_RENGLON_PROV(..., P_MIN_DESTINOS)`:
  - Paso 5: misma `COD_CUENTA_COMPRA` si está contabilizado.
  - Paso 5b: alícuota configurada para cada destino.
  - Paso 6: recalcula IVA e impuesto con `JKMT_TOTAL_IMP_ART_PROV_INV` y prorratea solo no gravado, exento y percepciones.
  - Centro de costo: el del original si está contabilizado.
  - Lo llaman `PROC_GET_CALC_DIV_RENG_PROV` (2), `PROC_INS_DIV_RENGLON_PROV` (2) y `PRV_CALC_CAMBIO_ART_PROV` (1).
- `PRV_CALC_CAMBIO_ART_PROV`: en un contabilizado, sobre el resultado anterior, exige la misma alícuota contra lo grabado y devuelve los importes del original. El mensaje es "El comprobante está contabilizado y el artículo X no tiene la misma alícuota que el renglón del artículo Y."
- `PROC_INS_DIV_RENGLON_PROV` inserta los renglones nuevos en `MAX(ORDEN) + i`, borra el original (la FK `FK_DET_COMPRO_PROV_COND_CC2` es `CASCADE`), vacía el staging y, si no está contabilizado, borra el asiento de módulo.
- `DET_COMPRO_PROV_COND_CC`:
  - Columnas: `COD_DET_COMP_PROV_CONDI_CC` (PK), `COD_COMPROBANTE_PROVEEDOR`, `ORDEN`, `COD_CONDICIONAL`, `IMPORTE_REFERENCIA` (`DOUBLE PRECISION`) y `ORIGEN`.
  - El trigger `CRE_DET_COMPRO_PROV_COND_CC` está **inactivo**: la PK se asigna con `GEN_ID(GEN_DET_COMPRO_PROV_COND_CC, 1)`, igual que en `PROC_ACT_COND_DET_COMP_PROV`.
  - `IMPORTE_REFERENCIA` es el `NETO` del renglón al generarse.
- `DET_COMPRO_PROV_ALI_COND_CC` tiene la misma estructura (PK `COD_DET_COMPPROV_ALI_CONDI_CC`, generador `GEN_DET_COMPRO_PROV_ALI_COND_CC`, trigger inactivo, `ORIGEN` 'ALICUOTAS', `IMPORTE_REFERENCIA` ≈ `IVA` del renglón) y **no tiene FK** al detalle. La generan `PROC_ACT_CONDICIONAL_COMP_PROV` y `PROC_ACT_CONDI_DETALI_COMPPROV`.

## Goals / Non-Goals

**Goals:**
- Que dividir un renglón de un contabilizado deje intactos, comprobante por comprobante, la suma de cada importe del detalle, el centro de costo, la cuenta de compra, las condicionales (en total) y el asiento.
- Reusar la regla de alícuota de la 6892 con el mismo mensaje.
- Mantener las firmas: ni el formulario ni los webservices cambian.

**Non-Goals:**
- Arreglar las filas de `DET_COMPRO_PROV_ALI_COND_CC` que la división no contabilizada o el cambio de artículo dejan huérfanas.
- Tocar `PRV_CALC_CAMBIO_ART_PROV` ni `PROC_UPD_CAMBIO_ART_RENG_PROV`.

## Decisions

### 1. El bloqueo por condicionales se elimina del todo
En `PRV_VAL_RENG_ORIG_DIV_PROV` sale la condición sobre `DET_COMPRO_PROV_COND_CC`. Ya no bloqueaba en el cambio de artículo ni en el no contabilizado, y ahora tampoco en la división de un contabilizado. `P_ES_CAMBIO_ART` queda en la firma, porque se sigue usando para el texto de los mensajes, y `V_ES_CONTAB` deja de usarse. El mensaje de dependencias deja de nombrar "centros de costo".

Alternativa descartada: que el bloqueo quede detrás de un flag. No queda ningún caso que bloquear.

### 2. Rama contabilizada en `PRV_CALC_DIV_RENGLON_PROV`
Con `V_ES_CONTAB = 1`:
- **5b (nuevo comportamiento)**: si la base gravable del original (`TOTAL - NO_GRAVADO - EXENTO - PERC_IVA - PERC_IMP`) es > 0, para cada destino del staging se suma `IVA`, `IMPUESTO`, `EXENTO` y `NO_GRAVADO` de `JKMT_TOTAL_IMP_ART_PROV_INV(destino, base_original, proveedor, FECHA)`, redondeados a 2 decimales. El IVA y el impuesto tienen que diferir en no más de 0,01 de lo grabado en el original, y el exento y el no gravado tienen que dar 0. Si no, una fila con el mismo mensaje que la 6892. Reemplaza al control de "alícuota configurada", que queda solo para el no contabilizado: la nueva regla es más estricta y lo incluye.
- **6 (nuevo comportamiento)**: `k = TOTALᵢ / TOTAL`. `IVA`, `IMPUESTO`, `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA` y `PERCEPCION_IMPUESTO` = `ROUND(original × k, 2)`, y el último destino recibe `original - acumulado`. `NETO = TOTALᵢ - (los seis)` e `IMPORTE = NETO + NO_GRAVADO + EXENTO`. Como `Σ TOTALᵢ = TOTAL` y los seis suman exacto, `Σ NETOᵢ = NETO` original.

El no contabilizado queda igual que hoy.

**Cambio de artículo** (`P_MIN_DESTINOS = 1`): un solo destino es el último, así que recibe exactamente los importes del original. Es lo mismo que después fija `PRV_CALC_CAMBIO_ART_PROV`. La regla de alícuota es la misma y con el mismo mensaje, así que el error sale antes pero el texto es idéntico. Por eso no hace falta tocar `PRV_CALC_CAMBIO_ART_PROV`.

Alternativa descartada: recalcular con la alícuota y validar que el total de IVA coincida. Tendría diferencias de redondeo entre renglones y no garantiza la suma exacta.

### 3. Traslado de condicionales en `PROC_INS_DIV_RENGLON_PROV`
Si `V_ES_CONTAB = 1`, después de insertar los renglones nuevos y **antes** del `DELETE` del original:
1. Para cada fila de `DET_COMPRO_PROV_COND_CC` del original (orden por PK), se recorren los renglones nuevos (`ORDEN > V_MAX_ORDEN`, por `ORDEN`) y se inserta una copia con `GEN_ID(GEN_DET_COMPRO_PROV_COND_CC, 1)`, el mismo `COD_CONDICIONAL` y `ORIGEN`, y `IMPORTE_REFERENCIA = ROUND(original × TOTALᵢ / TOTAL, 2)`. El último renglón recibe `original - acumulado`.
2. Lo mismo con `DET_COMPRO_PROV_ALI_COND_CC` y `GEN_DET_COMPRO_PROV_ALI_COND_CC`.
3. `DELETE` explícito de `DET_COMPRO_PROV_ALI_COND_CC` del original, porque no tiene FK. Las de `DET_COMPRO_PROV_COND_CC` se van con la cascada del `DELETE` del renglón.

Se prorratea el `IMPORTE_REFERENCIA` original en vez de usar el `NETO`/`IVA` de cada renglón nuevo. Así el total de cada condicional se conserva aunque el original no coincidiera con el neto (pasa en el 35% de las filas). `TOTALᵢ` se lee de los renglones ya insertados (`TOTAL` es `COMPUTED BY`) y `TOTAL` del original antes de borrarlo.

Es un acceso directo a tablas reales dentro de un SP de negocio, el mismo patrón que `PROC_UPD_CAMBIO_ART_RENG_PROV` (6892): no hay ningún SP que copie condicionales. No necesita un ADR porque no es acceso directo desde la app.

### 4. Orden de aplicación
Los tres son `CREATE OR ALTER` con la misma firma: 01 `PRV_VAL_RENG_ORIG_DIV_PROV`, 02 `PRV_CALC_DIV_RENGLON_PROV`, 03 `PROC_INS_DIV_RENGLON_PROV`. Los respaldos van antes en `rollback/`. Después se verifica `RDB$VALID_BLR` de los tres y de `PRV_CALC_CAMBIO_ART_PROV`, `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_SEMI_DIV_RENG_PROV`.

## Risks / Trade-offs

- [**BREAKING**: un contabilizado sin condicionales que hoy se divide en destinos de otra alícuota pasa a rechazarse] → Es el criterio pedido: la reclasificación no altera la contabilidad. Para otra alícuota, se borra el asiento y se regenera.
- [`JKMT_TOTAL_IMP_ART_PROV_INV` procesa solo la primera alícuota] → La comparación usa la suma de lo que devuelve, igual que la 6892, así que tiene la misma limitación que el cambio de artículo.
- [Condicionales de `ORIGEN` 'ARTICULO' copiadas a un artículo distinto] → Se conservan a propósito (decisión del desarrollador): corresponden al asiento vigente. Si se regenera el asiento, se recalculan.
- [La PK de las copias depende de generadores con triggers inactivos] → Se usa `GEN_ID` explícito, como el generador original. En DESARROLLO `GEN_DET_COMPRO_PROV_COND_CC` = `MAX(PK)` = 10808.
- [Dos destinos con el mismo artículo] → No pueden existir: el staging tiene clave única por artículo.

## Migration Plan

1. Respaldar los tres SPs en `rollback/` con `extract_ddl`.
2. Aplicar 01 a 03 en DESARROLLO con `jkmate-apply`.
3. Verificar con datos: un contabilizado con condicionales (división), uno sin condicionales con otra alícuota (rechazo), uno no contabilizado (sin cambios) y un cambio de artículo contabilizado (sin cambios).

Rollback: aplicar los tres `rollback/*.sql` en orden inverso. No hay cambios de esquema.

Producción: viaja como migración de los tres SPs. El formulario no cambia.
