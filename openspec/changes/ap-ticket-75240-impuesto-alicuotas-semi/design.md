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

El error está en el paso 2: `MONTO_IVA` = `D.IVA` para toda alícuota.

## Goals / Non-Goals

**Goals:**
- Que el impuesto cargado en la grilla llegue a la cabecera, al detalle de alícuotas y al asiento sin
  pasar por "Editar alícuotas".
- Cambio acotado a un SP, misma firma, sin tocar el formulario.

**Non-Goals:**
- Corregir comprobantes o asientos ya grabados (solo diagnóstico).
- Revisar `GENERAR_ASIENTO_PROV` ni el sistema Delphi.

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

## Migration Plan

1. Respaldo del SP actual en `rollback/` (task 1.1).
2. Aplicar `pendientes/01-PROC_INSERT_SEMI_DET_PROV_ALI.sql` en DESARROLLO (`jkmate-apply`, con ok).
3. Rollback: correr `rollback/01-PROC_INSERT_SEMI_DET_PROV_ALI-rollback.sql`.
4. Al archivar, la migración se sube al repositorio central (`jkmate-archive`).
