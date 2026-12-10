# Design

## Context

- VU (base `valles-unidos`, copia 2026-09-07): `DECIM_COMP` = 0, `DECIM_CONT` = 0, precompilador
  `FACT_SIN_DECIMAL` → `PROC_GET_CANT_DECIMALES` y `PROC_GET_CANT_DECIMALES_COMPRAS` devuelven 0.
  DESARROLLO: `DECIM_COMP` = 2, `DECIM_CONT` = 4.
- `JKMT_TOTAL_IMPORTE_ART_PROV_NET` en VU, Plenitud, Honduras y Tepic (copias locales) usa
  `PROC_GET_CANT_DECIMALES_COMPRAS` y ajusta el IVA solo con `CANT_DECIMALES > 0`. La de DESARROLLO (la que
  viajó en la migración 99) fija 2 salvo `PRJ_TEPIC` y ajusta siempre.
- `PROC_GUARDAR_SEMI_COMPPROVEEDOR` de VU redondea solo `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE`. Las
  líneas que vienen de la grilla ya llegan redondeadas por `JKMT_TOTAL_IMPORTE_ART_PROV[_NET]`. El que deja
  decimales es "Editar alícuotas" (`PROC_SET_SEMI_DET_COMP_PROV_ALI`, base × % / 100).
- La cabecera solo se redondea si el comprobante pasa por retenciones (`PROC_GEN_SEMI_RETENCIONES_JK3` →
  `PROC_REDONDEAR_COMP_PROV_JK3`).

## Goals / Non-Goals

**Goals:**
- Que la migración de `JKMT_TOTAL_IMPORTE_ART_PROV_NET` no meta centavos en clientes sin decimales.
- Recuperar en DESARROLLO (y, migrado, en VU) el redondeo del importe de las alícuotas que tenía VU.

**Non-Goals:**
- Redondear la cabecera (`COMPROBANTES_PROVEEDORES`) o el detalle al grabar: decisión del desarrollador
  (2026-12-10). No se llama a `PROC_REDONDEAR_COMP_PROV_JK3` desde el grabado.
- Corregir comprobantes ya grabados con decimales en VU.
- `JKMT_TOTAL_IMP_ART_PROV_NU` (redondea a 10 fijos) y percepciones: VU no tiene percepciones que liquiden
  automáticamente.

## Decisions

- **`_NET` con `PROC_GET_CANT_DECIMALES_COMPRAS`, rama `PRJ_TEPIC` intacta.** Es lo que usan el SP hermano
  `JKMT_TOTAL_IMPORTE_ART_PROV` y las versiones de los clientes; con `DECIM_COMP` = 2 (default) no cambia
  nada. La rama Tepic de DESARROLLO es posterior a su copia local y se respeta tal cual.
  Alternativa descartada: volver a la versión de VU entera (perdería el fix de `MAX(NETO_TOTAL)` y
  `TOTAL_AUX` del change anterior).
- **Ajuste de IVA solo con `CANT_DECIMALES > 0`.** Sin eso, con 0 decimales `IVA = TOTAL_AUX - ...` usa el
  total sin redondear y devuelve los centavos.
- **`ROUND(COALESCE(MONTO_IVA, 0), CANT_DECIMALES)` con `PROC_GET_CANT_DECIMALES`**, igual que la versión de
  VU (decimales de contabilidad, porque alimenta libro IVA/contabilidad). Variable `INTEGER` (VU la tenía
  `NUMERIC(13,3)`).
- Scripts partidos de la última versión aplicada en DESARROLLO (`aplicados/20261209-03` y
  `aplicados/20261104-04`), con un único cambio cada uno; la task de rollback verifica que el cuerpo vigente
  coincida antes de aplicar.

## Risks / Trade-offs

- Plenitud (`DECIM_COMP` = 0) también pasa a 0 decimales en `_NET`: es lo que ya tiene en su base.
- Clientes con `DECIM_CONT` < decimales reales de la alícuota pierden esos decimales en `IMPORTE`
  (comportamiento que VU ya tenía).
- Bases sin `PROC_GET_CANT_DECIMALES_COMPRAS` (Talisman) no pueden recibir esta migración ni la 99.
- Si se aplicara a VU solo la 99 sin esta, quedan centavos en líneas cargadas desde el neto: subir ambas
  juntas.
