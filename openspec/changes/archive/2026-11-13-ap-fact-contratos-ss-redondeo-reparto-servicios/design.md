# Design

## Context

Ver proposal.md (Why). Cadena de facturación de contratos SS:

`PROC_FACT_CONVENIO_CONTRATOS_SS` / `PROC_GENERA_FACT_CONTRATOS_SS` → `LIST_DET_TOTAL_CONTRATOS_SS`
(agrupa por servicio) → `LIST_DET_CONTRATOS_SS_XSERV` (reparte cada configuración entre sus
servicios). Con `PRJ_APOGEO` (Plenitud), el facturador inserta cada servicio por
`IMPORTE + DESCUENTO_APLICADO` y el descuento en una línea aparte, así que los dos valores tienen que
quedar en 2 decimales.

El SP es idéntico en DESARROLLO y en `plenitud-prod` (comparado el 2026-11-13). PK de
`CUOTAS_PERIODICAS_SERVICIOS`: (`COD_CONFIGURACION`, `COD_SERVICIO`).

## Goals / Non-Goals

**Goals:**
- Importes y descuentos por servicio con 2 decimales y suma exacta por configuración.

**Non-Goals:**
- Tocar `LIST_DET_TOTAL_CONTRATOS_SS`, los facturadores, `PROC_INSERT_DETALLE_COMPROBANTE` o
  `PROC_ACT_TOTAL_COMPRO_DE_DET`.
- Corregir comprobantes ya emitidos.

## Decisions

1. **Redondear en `LIST_DET_CONTRATOS_SS_XSERV`, no en el facturador.** Es el único lugar donde se
   generan los decimales y es común a los dos facturadores. Redondear en
   `LIST_DET_TOTAL_CONTRATOS_SS` (después de agrupar) dejaría sin cuadrar cada configuración y
   habría que repetir el ajuste allí.
2. **Sin coeficiente intermedio, producto en `DOUBLE PRECISION`**:
   `ROUND(CAST(IMPORTE_CONFIG AS DOUBLE PRECISION) * IMPORTE_SERV / TOTAL_SERV, 2)`. El
   `NUMERIC(8,6)` actual trunca y pierde centavos (0,021 en `M-0012-00765997`). El producto en
   `NUMERIC(18,3) * NUMERIC(18,3)` queda en escala 6 y desborda (`Integer overflow`) por encima de
   ~9,2·10^12: con los máximos de `plenitud-prod` (servicio 9.999.999, `MONTO` por configuración
   12.549.460) eso ocurre. En `DOUBLE PRECISION` (15-16 dígitos significativos) los montos con 2
   decimales entran sin pérdida y el `ROUND(..., 2)` vuelve a valores exactos; el residuo del último
   servicio garantiza la suma exacta aun ante un empate de redondeo en x,xx5.
3. **Residuo al servicio de mayor importe** (orden `IMPORTE, COD_SERVICIO`, el último del recorrido
   lo absorbe). Alternativa descartada: mayor `COD_SERVICIO` sin mirar el importe, porque podría
   generar una línea de ±0,01 en un servicio configurado en 0.
4. **Importe y descuento de la configuración se redondean a 2 decimales antes de repartir**, así el
   objetivo de la suma es un valor con 2 decimales. `DESCUENTO_CONFIG` nulo pasa a 0 (los
   consumidores ya hacen `COALESCE(...,0)` o `SUM`).
5. **Misma firma** (`CREATE OR ALTER`): ningún consumidor cambia.

## Risks / Trade-offs

- [Facturas con decimales ya emitidas quedan como están] → Fuera de alcance. Si el cliente lo pide,
  va como corrección de datos aparte.
- [El reparto puede diferir hasta 0,01 por servicio respecto de antes] → Es lo buscado: el total
  ahora cuadra con la cuota.
- [Configuraciones cuyas cuotas tienen 3 decimales en `SEMI_FILTRO_FACT_CONVENIOS.MONTO`] → Se
  redondean a 2; la diferencia contra la cuota es menor a 0,005.

## Migration Plan

Aplicar `01-list_det_contratos_ss_xserv-redondeo.sql` en DESARROLLO (flujo de `jkmate-apply`) y luego
subirlo al repositorio central de migraciones al archivar. Rollback: el DDL actual extraído a
`rollback/01-list_det_contratos_ss_xserv-rollback.sql`.
