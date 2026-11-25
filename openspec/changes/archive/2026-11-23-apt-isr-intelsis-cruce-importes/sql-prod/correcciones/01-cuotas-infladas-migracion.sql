/*
  Change: apt-isr-intelsis-cruce-importes (design D6, task 4.2 - causa 2: cuotas migradas infladas)
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/.
  Requiere ok propio del desarrollador. 1 sentencia (MERGE sobre CUOTAS).
  Que corrige: cuotas de creditos migrados (ventas < 01/01/2026, creditos del reporte ISR) cuyo MONTO
  supera en $1 o mas a su documento de Intelisis (MIG_CXC via CUOTAS.ID_MIG, x10.000), pagadas hasta
  el 31/12/2025 (decision del desarrollador 2026-11-20), sin vinculo con fondos/recibos/imputacion/
  referencia de cobro y con un solo pago. Fuente: TMP_CUOTAS_INFLADAS (07-tmp-cuotas-infladas.sql),
  filas con CORREGIR = 1.
  Ejemplo: credito 119896 (CEN4451), cuota 12: MONTO 1.551,278 -> 642,12 (SALDO_ANTERIOR); el
  documento de Intelisis (MIG_CXC 2686193) es 642,0837 y las cuotas vuelven a sumar 8.205.
  Campos: MONTO = MONTO_NUEVO y CAPITAL = MONTO_NUEVO (en las 5.459 filas, CAPITAL = MONTO antes de
  corregir). TOTAL es COMPUTED BY (CAPITAL + INTERES + PUNITORIO + GASTOS - DESCUENTO; INTERES,
  PUNITORIO y GASTOS valen 0 en estas cuotas), asi que queda en MONTO_NUEVO - DESCUENTO sin
  asignarlo (el primer intento con TOTAL en el SET fallo con "read-only column" y no aplico nada).
  DESCUENTO, fechas y el resto no cambian. Los triggers de UPDATE de CUOTAS no reaccionan a estos campos (TR_CUOTAS_UPD solo mira
  movimiento de fondos y comprobantes; TR_CUOTAS_UPD_FHAPLIC solo fechas de pago/rendicion nulas).
  Solo actualiza si la cuota sigue con el MONTO de la foto (C.MONTO = T.MONTO).
  Anticipado (2026-11-20): 5.459 cuotas de 5.458 creditos; el MONTO baja $5.133.121,16 en total
  (entre $1 y $15.433,52 por cuota). 5.294 toman SALDO_ANTERIOR y 165 el documento de Intelisis
  redondeado. Despues, 5.349 de los 5.458 creditos suman exactamente el total del comprobante.
  Rollback: correcciones/01-cuotas-infladas-migracion-rollback.sql (restaura MONTO, CAPITAL y TOTAL
  desde TMP_CUOTAS_INFLADAS, que guarda los valores originales). Antes de 99-tmp-drop.sql, exportar
  TMP_CUOTAS_INFLADAS (IBExpert) como respaldo permanente.
  Ejecucion por MCP: una sentencia por llamada a execute-query.
*/

MERGE INTO CUOTAS C
USING (SELECT T.COD_CREDITO, T.CUOTA, T.PAGO, T.MONTO, T.MONTO_NUEVO
       FROM TMP_CUOTAS_INFLADAS T
       WHERE T.CORREGIR = 1) T
ON (C.COD_CREDITO = T.COD_CREDITO AND C.PAGO = T.PAGO AND C.CUOTA = T.CUOTA)
WHEN MATCHED AND C.MONTO = T.MONTO THEN
  UPDATE SET C.MONTO = T.MONTO_NUEVO,
             C.CAPITAL = T.MONTO_NUEVO;
