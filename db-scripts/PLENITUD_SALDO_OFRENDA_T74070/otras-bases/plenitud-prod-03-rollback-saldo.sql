-- Ticket 74070 | Change: ap-ticket-74070-bajar-saldo-favor-ofrenda
-- Base: plenitud-prod. SOLO PARA REVERTIR el script 02, con ok del desarrollador.
-- Se verifica con C1 del script 01: esperado SALDO 1436878 en 5473.
UPDATE SALDOS_A_FAVOR_PROV S
SET S.SALDO = 1436878
WHERE S.COD_SALDO_FAVOR = 5473 AND S.COD_PROVEEDOR = 12130 AND S.COD_MOVIMIENTO_FONDO = 1160363
  AND S.MONTO = 1436878 AND S.SALDO = 0;
