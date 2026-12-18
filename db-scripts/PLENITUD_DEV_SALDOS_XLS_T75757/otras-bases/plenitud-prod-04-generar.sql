-- Ticket 75757 | Change: ap-ticket-75757-devolucion-saldos-favor-xls-dic
-- Base: plenitud-prod (nunca DESARROLLO). Excepcion vigente hasta el 31/12/2026. Con ok del desarrollador;
-- una sentencia por vez, con parametro change en execute-query (los SELECT sin change). Base ISO8859_1: sin acentos.
-- Genera las devoluciones con PROC_UPD_SEMI_DEV_SALDOS_FAV, con los parametros de la corrida masiva del 27/11/2026:
-- modalidad 'S' (una por saldo), fecha 15/12/2026, tipo 10368, talonario 10307, cuenta haber 13797 ANTICIPOS PLANES,
-- concepto vacio ("Devolucion " + concepto del pago), caja 1304 CAJA TESORERIA, usuario 246 JAKEMATE, MOD_SERVSO.
-- Todo o nada: si falla una devolucion, no queda grabada ninguna. No genera el asiento contable (importacion habitual).
-- Reemplazar <FILTRO> por el que devolvio el script 02. Rollback: plenitud-prod-05-rollback.sql.
-- Esperado: RESULTADO 1 y "Se generaron 1102 devoluciones".
SET TERM ^ ;
EXECUTE BLOCK
RETURNS (RESULTADO INTEGER, MENSAJE_ERROR VARCHAR(2000), DEVOLUCIONES INTEGER)
AS
DECLARE VARIABLE R INTEGER;
DECLARE VARIABLE M VARCHAR(2000);
BEGIN
  DEVOLUCIONES = 0;
  FOR SELECT RESULTADO, MENSAJE_ERROR
      FROM PROC_UPD_SEMI_DEV_SALDOS_FAV(<FILTRO>, 'S', '2026-12-15', 10368, 10307, 13797, NULL, 1304, 246, 'MOD_SERVSO')
      INTO :R, :M
  DO
  BEGIN
    RESULTADO = R;
    MENSAJE_ERROR = M;
    DEVOLUCIONES = DEVOLUCIONES + 1;
  END
  IF (COALESCE(RESULTADO, 0) <> 1) THEN
    EXCEPTION EX_TMP_75757 'PROC_UPD_SEMI_DEV_SALDOS_FAV: ' || COALESCE(MENSAJE_ERROR, 'sin resultado');
  SELECT COUNT(*) FROM SALDOS_A_FAVOR S JOIN TMP_75757_DEV_RESP T ON T.COD_SALDO_A_FAVOR = S.COD_SALDO_A_FAVOR
  WHERE T.FILTRO = <FILTRO> AND S.SALDO = 0 AND S.COD_MOVIMIENTO_FONDO_DEV IS NOT NULL
  INTO :DEVOLUCIONES;
  IF (DEVOLUCIONES <> 1102) THEN
    EXCEPTION EX_TMP_75757 'Saldos devueltos, se esperaban 1102: ' || DEVOLUCIONES;
  SUSPEND;
END^
SET TERM ; ^
