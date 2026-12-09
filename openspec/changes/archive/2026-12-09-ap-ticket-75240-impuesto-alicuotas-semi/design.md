# Design

## Context

Circuito de impuestos del comprobante de proveedor en `abm/ordenescompra` (1002011537), modalidad
`FACTURACIONPROVEEDORES` (ver proposal.md - Why):

1. La grilla `GRILLA_ARTICULOS` calcula `IVA` e `IMPUESTO` por línea (`getTotalImporteXArticulo` /
   `getTotalImporteXNeto`) y `GrabarDetComprobanteProveedor` los graba en `SEMI_DET_COMPROBANTES_PROV`
   (`insSemiDetComprteProv`). Las percepciones no se graban en el detalle.
2. `btnCerrar` llama a `insSemiDetAlicuotas` → `PROC_INSERT_SEMI_DET_PROV_ALI`, que arma
   `SEMI_DET_COMP_PROV_ALICUOTAS` con las alícuotas de `JKMT_TOTAL_IMP_ART_PROV_NU` (artículo) o
   `PROC_TOTAL_IMP_CONCEPTO_PROV` (concepto), y luego `PROC_SET_SEMI_PROV_ACT_TOTALES` resetea
   `IVA`/`IMPUESTO`/percepciones de cada línea y de la cabecera con la suma de `MONTO_IVA` por
   `ES_IVA`/`ES_PERCEPCION`.
3. "Editar alícuotas" (`PROC_SET_SEMI_DET_COMP_PROV_ALI`) recalcula `MONTO_IVA = base × % / 100`.
4. Al grabar, `PROC_GUARDAR_SEMI_COMPPROVEEDOR` copia `MONTO_IVA` a
   `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE`, y `GENERAR_ASIENTO_PROV` usa `C.IVA + C.IMPUESTO` de
   `COMPROBANTES_PROVEEDORES`.

Hay dos errores:

- **Paso 2**: `MONTO_IVA` = `D.IVA` para toda alícuota.
- **Paso 1, artículos con más de una alícuota**: los webservices de la grilla llaman a dos SPs "wrapper"
  que agregan las filas por alícuota:
  - (a) `JKMT_TOTAL_IMPORTE_ART_PROV` (precio con IVA incluido) suma `JKMT_TOTAL_IMP_ART_PROV_INV`, que
    calcula bien `NETO_TOTAL` (monto / (1 + suma de %)) pero en el loop por alícuota calcula cada una contra
    el bruto y corta en la primera (`suspend; exit;` sobrante). El wrapper recibe solo la fila de IVA y su
    ajuste de redondeo (`IVA = MONTO - NETO - ... - IMPUESTO`) deja en IVA todo el impuesto.
  - (b) `JKMT_TOTAL_IMPORTE_ART_PROV_NET` (desde el neto) hace `SUM(NETO_TOTAL)` sobre
    `JKMT_TOTAL_IMP_ART_PROV`, que devuelve el mismo `NETO_TOTAL` en cada fila (neto × N), y su total de
    control `TOTAL_AUX = PRECIO_UNITARIO + IVA` omite impuesto y percepciones, así el ajuste le resta el
    impuesto al IVA.

## Goals / Non-Goals

**Goals:**
- Que el impuesto cargado en la grilla llegue a la cabecera, al detalle de alícuotas y al asiento sin
  pasar por "Editar alícuotas".
- Que la grilla reparta IVA e impuesto de cada línea según sus alícuotas cuando el artículo tiene más de una.
- Cambios acotados a tres SPs, misma firma, sin tocar estructura ni eventos de los formularios.

**Non-Goals:**
- Corregir comprobantes o asientos ya grabados (solo diagnóstico).
- Revisar `GENERAR_ASIENTO_PROV` ni el sistema Delphi.
- Corregir `JKMT_TOTAL_IMP_ART_PROV_INV` (ver Decisions).

## Decisions

- **Monto por tipo desde la línea** (decidido con el desarrollador): IVA → `D.IVA`, impuesto →
  `D.IMPUESTO`, percepciones → `K.PERCEP_IVA`/`K.PERCEP_IMPUESTO`. Coincide con lo que ve el usuario en la
  grilla y no cambia el resultado de las líneas que solo tienen IVA.
  - Alternativa descartada: recalcular todo con `K.IVA + K.IMPUESTO + ...`. La función de artículos carga
    en la última alícuota la diferencia contra el `TOTAL` de la línea (que incluye no gravado y exento),
    así que puede no coincidir con la grilla.
  - Alternativa descartada: híbrido (línea si hay una sola alícuota del tipo, función si hay varias).
    Más complejo para un caso no reportado.
- **Arreglar en el SP y no en el JS**: el JS no conoce las alícuotas individuales; el SP es el único
  punto donde se generan (`JKMT_DONDE_SE_USA`: solo lo usa `abm/ordenescompra`; sin consumidores Delphi).
- Se mantiene `K.ES_IVA`/`K.ES_PERCEPCION` como hoy para las columnas `ES_IVA`/`ES_PERCEPCION` (las agrupa
  `PROC_SET_SEMI_PROV_ACT_TOTALES`).
- **Corregir los wrappers de la grilla, no `JKMT_TOTAL_IMP_ART_PROV_INV`** (decidido con el desarrollador
  tras la verificación 4.3):
  - `JKMT_TOTAL_IMPORTE_ART_PROV`: `NETO_TOTAL` = `MAX(NETO_TOTAL)` de `_INV` (ese valor es correcto);
    `IVA`, `IMPUESTO`, `PERCEP_IVA`, `PERCEP_IMPUESTO` = `SUM` sobre `JKMT_TOTAL_IMP_ART_PROV(:COD_ARTICULO,
    neto, :COD_PROVEEDOR, :FECHA_HASTA)`, el cálculo directo por tipo que ya usa `_NET` y reparte bien
    (`LEFBOV1.4`: neto 2.587.499,06 → IVA 258.749,91, impuesto 51.749,98). El resto (exento, no gravado,
    redondeo, `PRECIO_UNITARIO`) queda igual.
  - `JKMT_TOTAL_IMPORTE_ART_PROV_NET`: `MAX(NETO_TOTAL)` en vez de `SUM`, y `TOTAL_AUX = PRECIO_UNITARIO +
    IVA + IMPUESTO + PERCEP_IVA + PERCEP_IMPUESTO`.
  - Con una sola alícuota `SUM` = `MAX` y el resultado no cambia; solo cambian los artículos con varias
    alícuotas, que hoy salen mal.
  - Alternativa descartada: arreglar `_INV` (sacar el `exit` y calcular sobre el neto). Cambia las filas
    que devuelve y lo consumen además `PROC_GEN_ORDEN_COMPRAS_MAS`, `PROC_GEN_PRE_FACTURACION_PROV`,
    `PROC_GEN_RECEPCION_MERCADERIA`, `PRV_CALC_DIV_RENGLON_PROV` y `JKMT_TOTAL_IMP_ART_PROV_INV1`, que no
    se pueden verificar en este change.

## Risks / Trade-offs

- [Dos alícuotas del mismo tipo en una línea (ej. dos impuestos)] → cada una recibe el total de la línea y
  se duplica. Ya pasa hoy con el IVA; no hay caso reportado. Si aparece, se corrige con "Editar alícuotas"
  y se evalúa el criterio híbrido en otro change.
- [`JKMT_TOTAL_IMP_ART_PROV_NU` no resetea `ES_PERCEPCION`/`PERCEP_*` entre alícuotas] → una alícuota
  posterior a una percepción puede venir marcada como percepción. Es previo a este change y ya afecta la
  columna `ES_PERCEPCION`; se deja documentado, fuera de alcance.
- [Script central pendiente #37 `apt-asiento-prov-iva-no-computable` (toca `GENERAR_ASIENTO_PROV`,
  `DET_ASIENTOS_MODULOS`, `PROC_GET_CUENTA_X_COND_REG_PROV`) sin aplicar en la base local] → aplicarlo
  desde ClienteFlutterMigraciones antes de verificar el asiento, para probar contra la versión vigente.
- [Sin base de Valles Unidos registrada ni imágenes del ticket] → el escenario se reproduce en DESARROLLO
  con un artículo y proveedor configurados con una alícuota de impuesto; el diagnóstico se corre luego en
  la base del cliente.
- [Los wrappers también los usan `abm/generar_orden_compra` y `abm/recepcion_mercaderia`, y
  `PROC_GET_SEMI_DET_COMPPROV_CALC` / `PROC_GET_TMP_COMP_PROV_DET`] → el cambio solo altera artículos con
  varias alícuotas; se verifica con regresión de una línea solo IVA y el smoke de los tres formularios.
- [`JKMT_TOTAL_IMP_ART_PROV_INV` queda con su error] → sus otros consumidores siguen igual que hoy;
  se deja anotado como deuda para otro change.
- [Redondeo] → los centavos de diferencia siguen yendo al IVA (si hay IVA), como hoy.

## Migration Plan

1. Respaldo de los SPs actuales en `rollback/` (tasks 1.1 y 1.3).
2. Aplicar en DESARROLLO, en orden, `pendientes/01-PROC_INSERT_SEMI_DET_PROV_ALI.sql`,
   `02-JKMT_TOTAL_IMPORTE_ART_PROV.sql` y `03-JKMT_TOTAL_IMPORTE_ART_PROV_NET.sql` (`jkmate-apply`, con ok).
3. Rollback: correr el `rollback/` de cada uno.
4. Al archivar, la migración se sube al repositorio central (`jkmate-archive`).
