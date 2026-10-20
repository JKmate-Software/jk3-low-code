## Context

`PROC_GET_RECAUDACION_SERV_SEP` (ver `db-scripts/funeraria_calendario_cierre/aplicados/20261013-crear-proc-get-recaudacion-serv-sep.sql`)
ya distingue, para `TOTAL_COBRADO_MES`/`TOTAL_COBRADO_DIA`, dos caminos según el comprobante esté
financiado o no:
- No financiado (`COD_CREDITO IS NULL`): se considera cobrado si `PENDIENTE = 0`.
- Financiado (`COD_CREDITO IS NOT NULL`): el cobrado surge de sumar `CUOTAS.TOTAL` de las cuotas
  con `FECHA_PAGO` no nula.

`TOTAL_PENDIENTE_COBRO` hoy no usa ninguno de esos dos caminos directamente: se calcula como
`TOTAL_FACTURADO_MES - TOTAL_COBRADO_MES`, por lo que queda acotado al mismo mes que el resto de
los indicadores. Ver `proposal.md` - Why para el problema que esto genera.

Tablas involucradas: `COMPROBANTES` (`COD_SERVICIO_SEPELIO`, `ANULADO`, `COD_CREDITO`,
`PENDIENTE`, `TOTAL`) y `CUOTAS` (`COD_CREDITO`, `ANULADO`, `FECHA_PAGO`, `TOTAL`) — `CUOTAS` no
tiene FK directa a `COMPROBANTES`; el join existente usa `CUOTAS.COD_CREDITO = COMPROBANTES.COD_CREDITO`.

## Goals / Non-Goals

**Goals:**
- Que `TOTAL_PENDIENTE_COBRO` sea un acumulado histórico real: saldo impago de todo comprobante de
  servicio de sepelio facturado y no anulado, sin importar su mes de facturación.
- Reusar la misma distinción financiado/no-financiado que ya usa el procedure para
  `TOTAL_COBRADO_MES`, en vez de introducir un criterio nuevo.

**Non-Goals:**
- No se cambia la semántica de `TOTAL_FACTURADO_MES`, `TOTAL_COBRADO_MES` ni `TOTAL_COBRADO_DIA`.
- No se agrega un parámetro de período para el pendiente histórico (el pedido es que sea siempre
  acumulado, no filtrable).
- No se toca el JS del evento ni los controles `HTMLBOX` del formulario.

## Decisions

**Cálculo de `TOTAL_PENDIENTE_COBRO` por comprobante, sin acotar por fecha:**
- Comprobante no financiado (`COD_CREDITO IS NULL`, `COD_SERVICIO_SEPELIO` no nulo,
  `ANULADO = 0`): pendiente = `TOTAL` si `PENDIENTE = 1`, si no 0.
- Comprobante financiado (`COD_CREDITO IS NOT NULL`, mismas condiciones): pendiente =
  `TOTAL - SUM(CUOTAS.TOTAL)` de las cuotas con `ANULADO = 0` y `FECHA_PAGO` no nula, sin
  restricción de fecha (a diferencia de `TOTAL_COBRADO_MES`, que sí acota `FECHA_PAGO` al mes).

  Alternativa descartada: calcular el pendiente financiado como `SUM(CUOTAS.TOTAL)` de las cuotas
  con `FECHA_PAGO` nula (impagas) en vez de `TOTAL - cobrado`. Se descarta porque el total de
  cuotas no siempre coincide exactamente con `COMPROBANTES.TOTAL` (ajustes/intereses); restar
  sobre el total del comprobante es más consistente con cómo ya se calcula
  `TOTAL_FACTURADO_MES`/`TOTAL_COBRADO_MES` en el mismo procedure.

- Ambos casos se sumariza con una única consulta (`CASE WHEN COD_CREDITO IS NULL THEN ... ELSE ...
  END`) sobre `COMPROBANTES`, con subquery correlacionada a `CUOTAS` para el caso financiado, en
  vez de dos `SELECT` separados — evita duplicar el filtro base (`COD_SERVICIO_SEPELIO IS NOT
  NULL AND ANULADO = 0`).

## Risks / Trade-offs

- [Riesgo] Un comprobante financiado con cuotas pagadas por un monto mayor a `TOTAL` (ajuste,
  nota de crédito aplicada sobre cuotas) daría un pendiente negativo para ese comprobante →
  Mitigación: antes de aplicar el script, correr la consulta de pendiente histórico contra datos
  reales (`query_database`, solo lectura) y revisar si aparecen pendientes negativos por
  comprobante; si aparecen, acotar ese comprobante a `GREATEST(..., 0)` antes de sumarlo al total.
- [Riesgo] Al dejar de acotar por fecha, `TOTAL_PENDIENTE_COBRO` puede crecer de forma no evidente
  para el usuario si hay deuda vieja nunca regularizada → Mitigación: es el comportamiento pedido
  explícitamente en la tarea (mostrar el histórico real), no un efecto colateral a corregir.
- [Riesgo] Al reemplazar `TOTAL_FACTURADO_MES - TOTAL_COBRADO_MES` por una consulta propia, la
  consulta nueva recorre `COMPROBANTES`/`CUOTAS` sin acotar por fecha → Mitigación: el filtro base
  sigue siendo `COD_SERVICIO_SEPELIO IS NOT NULL`, que ya es selectivo (solo comprobantes de
  servicios de sepelio); si el volumen resulta relevante, confirmar con el desarrollador si hace
  falta un índice sobre `COMPROBANTES.COD_SERVICIO_SEPELIO` antes de aplicar el script.
