-- Change: apt-alocal-terreno-tipo-21 (design D1, D2, D3)
-- Base: tepic-test (prueba) y despues tepic-prod. Con ok explicito del desarrollador para cada base;
-- se ejecuta con el parametro `change` = apt-alocal-terreno-tipo-21 y params = [<esperado>].
-- <esperado> = cantidad de filas de U1 (tepic-prod-01) en ESA base, recien medida.
--
-- Una sola sentencia (EXECUTE BLOCK): todo o nada. Si el universo no coincide con <esperado>,
-- no toca nada y devuelve N_UNIVERSO con N_UPD = N_INS = -1.
-- Idempotente: los contratos corregidos pasan a tipo 21 y salen del universo; el INSERT se saltea
-- si el contrato ya tiene fila en CONTRATOS_PARCELAS (PK COD_CONTRATO_PARCELA).
-- Resultado esperado en tepic-prod (2026-12-01): N_UNIVERSO = 226, N_UPD = 226, N_INS = 226.
-- Inverso: tepic-prod-04-rollback.sql.

EXECUTE BLOCK (P_ESPERADO INTEGER = ?)
RETURNS (N_UNIVERSO INTEGER, N_UPD INTEGER, N_INS INTEGER)
AS
  DECLARE VARIABLE V_CONTRATO INTEGER;
  DECLARE VARIABLE V_PARCELA INTEGER;
  DECLARE VARIABLE V_IMPORTE DECIMAL(18, 2);
  DECLARE VARIABLE V_CUOTAS INTEGER;
  DECLARE VARIABLE V_EXISTE INTEGER;
BEGIN
  N_UPD = 0;
  N_INS = 0;

  SELECT COUNT(*)
  FROM PARCELA pa
  JOIN PROPUESTA p ON p.COD_PARCELA = pa.COD_PARCELA
  JOIN CONTRATOS c ON c.COD_PROPUESTA = p.COD_PROPUESTA
  JOIN MIG_VICSFCONTRATOD d ON d.COD_CONTRATO_JK = c.COD_CONTRATO
  WHERE pa.COD_ESTADO = 44
    AND COALESCE(c.ANULADO, 0) = 0
    AND c.COD_TIPO_CONTRATO IN (18, 19)
    AND d.ARTICULO = 'ALOCAL-0002'
  INTO :N_UNIVERSO;

  IF (N_UNIVERSO <> P_ESPERADO) THEN
  BEGIN
    N_UPD = -1;
    N_INS = -1;
    SUSPEND;
    EXIT;
  END

  FOR SELECT c.COD_CONTRATO, p.COD_PARCELA, d.VICSFPRECIOCTE_JK, d.VICSFNUMPAGOS
      FROM PARCELA pa
      JOIN PROPUESTA p ON p.COD_PARCELA = pa.COD_PARCELA
      JOIN CONTRATOS c ON c.COD_PROPUESTA = p.COD_PROPUESTA
      JOIN MIG_VICSFCONTRATOD d ON d.COD_CONTRATO_JK = c.COD_CONTRATO
      WHERE pa.COD_ESTADO = 44
        AND COALESCE(c.ANULADO, 0) = 0
        AND c.COD_TIPO_CONTRATO IN (18, 19)
        AND d.ARTICULO = 'ALOCAL-0002'
      INTO :V_CONTRATO, :V_PARCELA, :V_IMPORTE, :V_CUOTAS
  DO
  BEGIN
    UPDATE CONTRATOS SET COD_TIPO_CONTRATO = 21
    WHERE COD_CONTRATO = :V_CONTRATO AND COD_TIPO_CONTRATO IN (18, 19);
    N_UPD = N_UPD + ROW_COUNT;

    SELECT COUNT(*) FROM CONTRATOS_PARCELAS WHERE COD_CONTRATO_PARCELA = :V_CONTRATO INTO :V_EXISTE;
    IF (V_EXISTE = 0) THEN
    BEGIN
      INSERT INTO CONTRATOS_PARCELAS (COD_CONTRATO_PARCELA, COD_PARCELA, COD_LISTA_PRECIO, CANTIDAD_CUOTAS,
                                      IMPORTE_PARCELA, CANTIDAD_LUGARES_HABILITA)
      VALUES (:V_CONTRATO, :V_PARCELA, 1322, :V_CUOTAS, :V_IMPORTE, 24);
      N_INS = N_INS + 1;
    END
  END

  SUSPEND;
END
