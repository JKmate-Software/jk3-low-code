/*
  Change: apt-isr-intelsis-cruce-importes
  Rollback de correcciones/01-cuotas-infladas-migracion.sql. Restaura MONTO y CAPITAL (TOTAL es
  COMPUTED BY y se recalcula solo) de las
  cuotas corregidas con los valores originales guardados en TMP_CUOTAS_INFLADAS (foto tomada con
  07-tmp-cuotas-infladas.sql el 2026-11-20, antes de corregir). Solo restaura las que siguen con el
  MONTO corregido (C.MONTO = T.MONTO_NUEVO).
  Requiere que TMP_CUOTAS_INFLADAS exista: si ya se ejecuto 99-tmp-drop.sql, restaurarla primero desde
  el export de IBExpert.
  Ejecucion por MCP: una sentencia por llamada a execute-query.
*/

MERGE INTO CUOTAS C
USING (SELECT T.COD_CREDITO, T.CUOTA, T.PAGO, T.MONTO, T.CAPITAL, T.MONTO_NUEVO
       FROM TMP_CUOTAS_INFLADAS T
       WHERE T.CORREGIR = 1) T
ON (C.COD_CREDITO = T.COD_CREDITO AND C.PAGO = T.PAGO AND C.CUOTA = T.CUOTA)
WHEN MATCHED AND C.MONTO = T.MONTO_NUEVO THEN
  UPDATE SET C.MONTO = T.MONTO,
             C.CAPITAL = T.CAPITAL;
