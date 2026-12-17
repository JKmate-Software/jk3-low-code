-- Ticket 74070 | Change: ap-ticket-74070-bajar-saldo-favor-ofrenda
-- Base: plenitud-prod (nunca DESARROLLO). Con ok del desarrollador; una sentencia, con parametro change.
-- Lleva a 0 el saldo a favor de P-0101-00003893 (La Ofrenda). No toca el documento ni su asiento.
-- Rollback: script 03. Esperado: COD_SALDO_FAVOR 5473, SALDO 0. Si devuelve NULL, el saldo cambio y no se actualizo nada.
UPDATE SALDOS_A_FAVOR_PROV S
SET S.SALDO = 0
WHERE S.COD_SALDO_FAVOR = 5473 AND S.COD_PROVEEDOR = 12130 AND S.COD_MOVIMIENTO_FONDO = 1160363
  AND S.MONTO = 1436878 AND S.SALDO = 1436878
RETURNING S.COD_SALDO_FAVOR, S.SALDO;
