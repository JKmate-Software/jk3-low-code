/*
  Change: apt-isr-intelsis-cruce-importes
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/:
  no se aplica en DESARROLLO. Requiere ok explicito del desarrollador (grupo DDL: 01 a 04).
  Contenido: TMP_EMPAREJAR_ISR, empareja cada fila del Excel con un contrato de TMP_COBROS_ACT_RES
  (design D2). Lo llama TMP_REGENERAR_COBROS_ACT v2.
  Inverso: DROP PROCEDURE TMP_EMPAREJAR_ISR; (antes, reaplicar el TMP_REGENERAR_COBROS_ACT anterior)
  Ejecucion por MCP: una sentencia por llamada a execute-query, en este orden; los procedures se
  envian sin SET TERM.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE TMP_EMPAREJAR_ISR (
  P_NRO_CORRIDA INTEGER
)
AS
/*
  Nombre: TMP_EMPAREJAR_ISR
  Descripcion: Reemplaza TMP_ISR_PAR por el emparejamiento de la corrida P_NRO_CORRIDA. Cada fila de
               TMP_ISR_INTELSIS cuyo contrato esta en TMP_COBROS_ACT_RES (puente MIG_ID ->
               MIG_CONTRATO.COD_PROPUESTA) toma un contrato JK de esa propuesta todavia libre:
               primero con la misma familia de articulo (5 primeros caracteres de TIPO_CONTRATO del
               Excel contra DET_COMPROBANTES.COD_ARTICULO del comprobante del contrato), y si no hay,
               cualquiera; en ambos casos el de TOTAL_DEL_PRODUCTO mas cercano. Las filas y contratos
               que quedan sin pareja se registran con METODO 'SIN_PAR'. Procedure ejecutable, escribe
               solo en TMP_ISR_PAR. Objeto descartable del change apt-isr-intelsis-cruce-importes.
  Ultima modificacion: 2026-11-20
*/
  DECLARE VARIABLE V_NRO_FILA INTEGER;
  DECLARE VARIABLE V_COD_PROPUESTA INTEGER;
  DECLARE VARIABLE V_ARTICULO VARCHAR(50);
  DECLARE VARIABLE V_TOTAL DOUBLE PRECISION;
  DECLARE VARIABLE V_COD_CONTRATO INTEGER;
  DECLARE VARIABLE V_METODO VARCHAR(20);
BEGIN
  DELETE FROM TMP_ISR_PAR;

  FOR
    SELECT I.NRO_FILA, MC.COD_PROPUESTA, I.TIPO_CONTRATO, COALESCE(I.TOTAL_DEL_PRODUCTO, 0)
    FROM TMP_ISR_INTELSIS I
    INNER JOIN MIG_CONTRATO MC ON MC.ID = I.MIG_ID
    WHERE EXISTS (SELECT 1 FROM TMP_COBROS_ACT_RES R WHERE R.COD_PROPUESTA = MC.COD_PROPUESTA)
    ORDER BY MC.COD_PROPUESTA, I.NRO_FILA
    INTO :V_NRO_FILA, :V_COD_PROPUESTA, :V_ARTICULO, :V_TOTAL
  DO
  BEGIN
    V_COD_CONTRATO = NULL;
    V_METODO = 'SIN_PAR';

    SELECT FIRST 1 R.COD_CONTRATO
    FROM TMP_COBROS_ACT_RES R
    WHERE R.COD_PROPUESTA = :V_COD_PROPUESTA
      AND NOT EXISTS (SELECT 1 FROM TMP_ISR_PAR P WHERE P.COD_CONTRATO = R.COD_CONTRATO)
      AND EXISTS (SELECT 1 FROM DET_COMPROBANTES D
                  WHERE D.COD_TALONARIO = R.COD_TALONARIO AND D.NRO_COMPROBANTE = R.NRO_COMPROBANTE
                  AND LEFT(D.COD_ARTICULO, 5) = LEFT(:V_ARTICULO, 5))
    ORDER BY ABS(COALESCE(R.TOTAL_DEL_PRODUCTO, 0) - :V_TOTAL), R.COD_CONTRATO
    INTO :V_COD_CONTRATO;

    IF (:V_COD_CONTRATO IS NOT NULL) THEN
      V_METODO = 'ARTICULO';
    ELSE
    BEGIN
      SELECT FIRST 1 R.COD_CONTRATO
      FROM TMP_COBROS_ACT_RES R
      WHERE R.COD_PROPUESTA = :V_COD_PROPUESTA
        AND NOT EXISTS (SELECT 1 FROM TMP_ISR_PAR P WHERE P.COD_CONTRATO = R.COD_CONTRATO)
      ORDER BY ABS(COALESCE(R.TOTAL_DEL_PRODUCTO, 0) - :V_TOTAL), R.COD_CONTRATO
      INTO :V_COD_CONTRATO;

      IF (:V_COD_CONTRATO IS NOT NULL) THEN
        V_METODO = 'SOLO_TOTAL';
    END

    INSERT INTO TMP_ISR_PAR (NRO_CORRIDA, NRO_FILA, COD_CONTRATO, METODO)
    VALUES (:P_NRO_CORRIDA, :V_NRO_FILA, :V_COD_CONTRATO, :V_METODO);
  END

  /* Filas del Excel sin contrato JK en el resultado (no deberia haber con el cruce de cantidades en 0) */
  INSERT INTO TMP_ISR_PAR (NRO_CORRIDA, NRO_FILA, COD_CONTRATO, METODO)
  SELECT :P_NRO_CORRIDA, I.NRO_FILA, NULL, 'SIN_PAR'
  FROM TMP_ISR_INTELSIS I
  WHERE NOT EXISTS (SELECT 1 FROM TMP_ISR_PAR P WHERE P.NRO_FILA = I.NRO_FILA);

  /* Contratos JK que no tomo ninguna fila del Excel */
  INSERT INTO TMP_ISR_PAR (NRO_CORRIDA, NRO_FILA, COD_CONTRATO, METODO)
  SELECT :P_NRO_CORRIDA, NULL, R.COD_CONTRATO, 'SIN_PAR'
  FROM TMP_COBROS_ACT_RES R
  WHERE NOT EXISTS (SELECT 1 FROM TMP_ISR_PAR P WHERE P.COD_CONTRATO = R.COD_CONTRATO);
END^

SET TERM ; ^
