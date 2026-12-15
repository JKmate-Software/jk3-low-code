# Design

## Context

Ver proposal.md (Why) y `docs/explorations/tarea-6768-con-dif-facturas-hijas-analisis.md`, que tiene la fórmula de
X, los grupos y la consulta de detección.

Datos de tepic-prod relevantes (2026-11-17):
- `CUOTAS.TOTAL` es un campo calculado: `CAPITAL + INTERES + PUNITORIO + GASTOS - DESCUENTO`. Solo se actualizan
  `MONTO` y `CAPITAL`.
- En los 85 casos `INTERES`, `PUNITORIO` y `GASTOS` son 0 y `MONTO = CAPITAL` en los dos pagos (lo exige el
  filtro), así que X va completo a `CAPITAL`.
- Los triggers de `CUOTAS` no reaccionan a cambios de importes: `TR_CUOTAS_UPD` registra historial solo ante
  cambios de comprobantes o de movimiento, y `TR_CUOTAS_UPD_FHAPLIC` solo ante una rendición nueva.
- Firebird 3.0.10: cada sentencia tiene un límite de 64 KB.
- `PROC_PROCESAR_PAGOS_YF` ya está corregido en prod, así que no se generan casos nuevos.

## Goals / Non-Goals

**Goals:**
- Que los 85 recibos del grupo 0 cuadren y el pendiente de cada cuota refleje lo que el cliente debe.
- Una corrección determinística y revisable fila por fila, que no toque nada si los datos cambiaron desde el
  análisis.

**Non-Goals:**
- Grupos 1 a 4, cuotas periódicas y Plenitud (ver proposal.md).
- Tocar el pago de la NC, la factura del crédito o la NC emitida: el descuento ya está bien documentado. Solo
  estaba mal la partición de la cuota.

## Decisions

1. **Script estático, generado desde prod, con los valores actuales en el `WHERE`.** Cada `UPDATE` fija el valor
   nuevo y exige el viejo (`MONTO`, `CAPITAL` y, en el pendiente, `COD_MOVIMIENTO_FONDO IS NULL AND FECHA_RENDICION
   IS NULL`). Después de cada uno, `IF (ROW_COUNT <> 1) THEN EXCEPTION`. Alternativa descartada: un bloque que
   recalcule la detección al ejecutarse. Corrige lo que encuentre en ese momento, sin una lista revisada ni un
   rollback exacto.
2. **Dos `EXECUTE BLOCK` (43 + 42 cuotas), cada uno atómico.** El bloque único medía 67 KB, por encima del límite
   de Firebird 3. Si un lote aborta, no deja cambios. El lote 2 no se corre si falló el 1.
3. **`EXC_REG_BLOQUEADO_MODIFICACION` con mensaje propio** para abortar. Ya existe en prod, y crear una excepción
   nueva sería DDL en una base de cliente.
4. **Rollback estático simétrico** (`rollback/correccion-cuotas-con-dif-rollback.sql`): restaura los valores
   previos y exige los corregidos, con los mismos lotes.
5. **Aplicación manual por el desarrollador en tepic-prod.** Según `db-scripts/README.md`, el agente no ejecuta
   scripts de `db-scripts/` en una base de cliente. El agente sí corre las consultas de verificación (`SELECT`)
   antes y después.
6. **X = diferencia exacta del recibo**, no la X recalculada con la fórmula (difieren en ≤ 0,004 por el redondeo
   del SP viejo). Así el recibo cuadra al milésimo.

## Risks / Trade-offs

- [Un pendiente se cobra entre el análisis y la aplicación] → El `WHERE` no coincide y el lote aborta. Se regenera
  el script excluyendo ese caso, que pasa al grupo 1.
- [Lote 1 aplicado y lote 2 falla] → Queda un estado parcial pero consistente: cada cuota se corrige completa o no
  se corrige. Se puede revertir solo el lote 1 con el rollback.
- [Cuotas facturadas: el pendiente queda X por debajo del importe de la factura del crédito] → Es lo correcto: X ya
  está cubierto por la NC emitida en el pago parcial. Antes de la corrección el cliente debía X de más.
- [El análisis de los grupos 1 a 4 puede tocar recibos de este lote] → Los recibos 720514, 720522, 720032, 720564
  y 720767 se corrigen acá por su propia cuota. El análisis aparte tiene que partir de que esos recibos ya cuadran
  (lo dice el análisis).

## Migration Plan

1. Re-correr en tepic-prod la consulta de detección y confirmar que sigue devolviendo los mismos 85 casos con los
   mismos valores. Si cambió, regenerar el script y el rollback.
2. El desarrollador aplica el lote 1 y después el lote 2 en tepic-prod.
3. Verificar con la consulta de detección (vacía) y con `LIST_FACTHIJAS_A_GENERAR`.
4. Rollback: correr los lotes aplicados de `rollback/correccion-cuotas-con-dif-rollback.sql`.
