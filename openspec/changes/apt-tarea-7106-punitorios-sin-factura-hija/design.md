# Design

## Context

- `PROC_LIST_RECUPERO_IVA`, sección PUNITORIOS, hace `LEFT JOIN COMPROBANTES C` sobre
  `CUOTAS.COD_TALONARIO/NRO_COMPROBANTE_FACTURA_HIJA`, agrupa por esa hija y busca su UUID en
  `TIMBRADOS_XML_WS`.
- `PROC_GENERAR_FACTURAS_HIJAS_MOV` arma un grupo por crédito con las cuotas del recibo sin hija y, después
  de crear la hija por `SUM(MONTO) - SUM(DESCUENTO)`, hace `UPDATE CUOTAS` sobre todas las cuotas del
  crédito en ese recibo, incluidas las de punitorio (`MONTO = 0`). Por eso la cuota de punitorio queda con
  el número de una hija que no la contiene.
- `PROC_LIST_RECUPERO_IVA` vive en tepic-prod bajo la excepción vigente hasta 2026-12-31 (versión actual
  = `aplicados/20261126-05-...`, 25.951 caracteres). `PROC_GENERAR_FACTURAS_HIJAS_MOV` no está en la
  excepción y es igual en DESARROLLO y tepic-prod (4.831 caracteres).
- `TR_CUOTAS_UPD` registra en `TMP_HIST_CUOTAS` la hija anterior cada vez que `NRO_COMPROBANTE_FACTURA_HIJA`
  cambia o pasa a NULL.

## Goals / Non-Goals

**Goals:**
- Reporte correcto ya, sin esperar la limpieza de datos (orden pedido por el desarrollador).
- Que el proceso de hijas deje de marcar punitorios y que los datos existentes queden consistentes.

**Non-Goals:**
- Cambiar qué comprobante se usa como origen del punitorio en el reporte (sigue siendo la factura del
  crédito, `COD_TALONARIO/NRO_COMPROBANTE_FACTURACION`), ni sus importes.
- Tocar `JKMT_REGENERAR_FACT_HIJAS`, `PROC_ANULAR_FACT_HIJA` ni otros procesos que copian o anulan la
  marca: copian la que ya existe y, con la limpieza, dejan de verla en punitorios.

## Decisions

1. **Reporte: anular la hija en PUNITORIOS en vez de filtrar por tipo de cuota.** Se quita el `LEFT JOIN`
   a la hija, se saca del `GROUP BY` y se ponen en NULL las cinco columnas. Así el reporte queda bien aunque
   todavía haya datos sin limpiar o un proceso futuro vuelva a marcar. Alternativa descartada: depender solo
   de la limpieza (el reporte de octubre no se puede corregir hasta tener la limpieza aplicada y validada).
2. **Definición de "cuota de punitorio"**: `MONTO = 0 AND PUNITORIO > 0 AND COALESCE(DESCUENTO, 0) = 0`.
   La misma en el proceso, la limpieza y los specs. Una cuota con `MONTO = 0` y descuento sigue su camino
   actual (el descuento se resta de la hija).
3. **Proceso de hijas: excluir en el `FOR` y en el `UPDATE`.** Excluir solo en el `UPDATE` dejaría que un
   recibo que solo cobra punitorios genere una hija en 0; excluir en el `FOR` evita ese grupo. El importe de
   la hija no cambia (las cuotas excluidas suman `MONTO = 0`).
4. **Destinos**:
   - Script 06 (reporte): tepic-prod por la excepción, con ok puntual.
   - Script 01 (proceso): DESARROLLO por el flujo normal; llega a tepic-prod por el repositorio de
     migraciones (ClienteFlutterMigraciones) al archivar.
   - Script 02 (limpieza): DESARROLLO por el flujo normal y tepic-prod por el agente con
     `firebird-clientes`, con ok puntual (decisión del desarrollador del 2026-12-03). La limpieza en
     tepic-prod va **después** de que el proceso corregido esté en tepic-prod; si no, cada hija nueva
     vuelve a marcar punitorios.
5. **Respaldo de la limpieza**: además del historial de `TR_CUOTAS_UPD`, antes de cada `UPDATE` se genera
   por base un `rollback/...-<base>-rollback.sql` con un `UPDATE` por cuota (`COD_CREDITO`, `CUOTA`, `PAGO`
   = PK de `CUOTAS`). Sin `EXISTS` correlacionados en tepic-prod.

## Risks / Trade-offs

- [Algún proceso o reporte usa la hija de la cuota de punitorio para llegar al recibo o al timbrado] → No se
  encontró ninguno: `PROC_LIST_RECUPERO_IVA` era el único lector que mostraba la hija de punitorios, y los
  procesos que la leen (`JKMT_REGENERAR_FACT_HIJAS`, `PROC_ANULAR_FACT_HIJA`) operan sobre la hija, cuyo
  vínculo con el capital no cambia. `TMP_HIST_CUOTAS` y el rollback permiten reponer.
- [Hijas que quedan sin cuotas tras la limpieza] → Medido: 5 desde 2025, todas ya anuladas.
- [Volumen del `UPDATE` en tepic-prod: 4.899 filas, un solo statement] → Tamaño acotado; se corre fuera de
  horario si el desarrollador lo indica. El trigger agrega 4.899 filas a `TMP_HIST_CUOTAS`.
- [Agrupar filas de PUNITORIOS] → Cambia la cantidad de filas, no los importes; el control contra el mayor
  (`PROC_LIST_CRUCE_RECUPERO_IVA`) suma por comprobante y no se ve afectado.

## Migration Plan

1. tepic-prod: respaldo y script 06 (reporte). Verificación de octubre.
2. DESARROLLO: respaldo y script 01 (proceso); respaldo y script 02 (limpieza).
3. El desarrollador sube el script 01 al repositorio de migraciones y lo aplica en tepic-prod desde
   ClienteFlutterMigraciones (task 2.4), antes de archivar.
4. tepic-prod: respaldo y script 02 (limpieza), con ok puntual.

Rollback: script 06 → `rollback/06-...` (versión 05); script 01 → `rollback/01-...`; script 02 → el
`rollback/02-...-<base>-rollback.sql` de cada base.
