-- Ticket 75757 | Change: ap-ticket-75757-devolucion-saldos-favor-xls-dic
-- Base: plenitud-prod (nunca DESARROLLO). Excepcion vigente hasta el 31/12/2026. Con ok del desarrollador;
-- una sentencia por vez, con parametro change en execute-query (los SELECT sin change). Base ISO8859_1: sin acentos.
-- Rollback de la generacion (solo si hace falta). Valido mientras las devoluciones NO tengan asiento contable
-- (C5 del script 01: SIN_ASIENTO = N). Con asiento, se revierten por el circuito del sistema y se define aparte.
-- Anula los movimientos de devolucion y restaura SALDO y COD_MOVIMIENTO_FONDO_DEV desde TMP_75757_DEV_RESP.
-- Reemplazar <FILTRO>. Esperado: MOVS 1102, SALDOS 1102.
SET TERM ^ ;
EXECUTE BLOCK
RETURNS (MOVS INTEGER, SALDOS INTEGER)
AS
BEGIN
  IF (EXISTS(SELECT 1 FROM SALDOS_A_FAVOR S JOIN TMP_75757_DEV_RESP T ON T.COD_SALDO_A_FAVOR = S.COD_SALDO_A_FAVOR
             JOIN MOVIMIENTOS_FONDOS M ON M.COD_MOVIMIENTO_FONDO = S.COD_MOVIMIENTO_FONDO_DEV
             WHERE T.FILTRO = <FILTRO> AND M.COD_ASIENTO_CONTABLE IS NOT NULL)) THEN
    EXCEPTION EX_TMP_75757 'Hay devoluciones con asiento contable: no se revierten con este script.';

  UPDATE MOVIMIENTOS_FONDOS M SET M.ANULADO = 1
  WHERE M.COD_MOVIMIENTO_FONDO IN (SELECT S.COD_MOVIMIENTO_FONDO_DEV FROM SALDOS_A_FAVOR S
                                   JOIN TMP_75757_DEV_RESP T ON T.COD_SALDO_A_FAVOR = S.COD_SALDO_A_FAVOR
                                   WHERE T.FILTRO = <FILTRO>);
  MOVS = ROW_COUNT;

  UPDATE SALDOS_A_FAVOR S
  SET S.SALDO = (SELECT T.SALDO FROM TMP_75757_DEV_RESP T WHERE T.COD_SALDO_A_FAVOR = S.COD_SALDO_A_FAVOR),
      S.COD_MOVIMIENTO_FONDO_DEV = NULL
  WHERE S.COD_SALDO_A_FAVOR IN (SELECT T.COD_SALDO_A_FAVOR FROM TMP_75757_DEV_RESP T WHERE T.FILTRO = <FILTRO>);
  SALDOS = ROW_COUNT;

  IF (MOVS <> 1102 OR SALDOS <> 1102) THEN
    EXCEPTION EX_TMP_75757 'Rollback: se esperaban 1102 y 1102: ' || MOVS || ' y ' || SALDOS;
  SUSPEND;
END^
SET TERM ; ^
