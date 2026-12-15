/*
  Change: apt-isr-intelsis-cruce-importes (task 4.4 - emparejamiento insuficiente)
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/.
  Requiere ok explicito del desarrollador. 1 sentencia: CREATE OR ALTER PROCEDURE TMP_EMPAREJAR_ISR.
  Reemplaza la v1 (02-tmp-emparejar-isr.sql).
  Inverso: volver a aplicar la sentencia de 02-tmp-emparejar-isr.sql.
  Motivo (revision de las 19 filas SIN_PAR de la corrida 11): la v1 recorria las filas del Excel en
  orden de NRO_FILA y, si una fila no encontraba contrato libre de su familia de articulo, tomaba
  cualquier contrato libre de la propuesta (SOLO_TOTAL). Asi una fila anterior le quitaba el contrato
  a la fila que si era de su articulo, que despues quedaba SIN_PAR. 8 casos:
    - Fila de $1 / $0,996 de otro articulo antes de la fila real: MA8796 (13231 ATAU-4820 $0,996 se
      llevaba 129643 SERV-0027; 13232 SERV-0027 $10.350 quedaba SIN_PAR), MA8824, BR4273, BR4737.
    - Fila duplicada en el Excel antes de la fila de otro articulo: CEN6267 (14945, copia de 14925
      ATAU-4400, se llevaba 132121 SERV-0007; 14946 SERV-0007 quedaba SIN_PAR), CEN7298, FRE1359.
    - (CEN7292 ya emparejaba bien: su copia es la que queda SIN_PAR.)
  Cambio: dos pasadas. Primero todas las filas buscan contrato de su familia de articulo (ARTICULO);
  despues, las que quedaron sin pareja buscan cualquier contrato libre (SOLO_TOTAL). Mismo criterio de
  desempate (TOTAL_DEL_PRODUCTO mas cercano, COD_CONTRATO).
  Esperado en la corrida siguiente: SIN_PAR 19 -> 19 (cambia cuales filas quedan: la de $1 o la copia
  duplicada en vez de la fila real), y desaparecen las diferencias de nivel R de esos 8 contratos que
  venian del mal emparejamiento (abonos de 129643, 129818, 134082, 137193; total/precio/IVA y abonos
  de CEN6267).
  Ejecucion por MCP: enviar el CREATE OR ALTER PROCEDURE ... END sin SET TERM.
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
               MIG_CONTRATO.COD_PROPUESTA) toma un contrato JK de esa propuesta todavia libre, en dos
               pasadas: 1) misma familia de articulo (5 primeros caracteres de TIPO_CONTRATO del Excel
               contra DET_COMPROBANTES.COD_ARTICULO del comprobante del contrato); 2) las filas que
               quedaron sin pareja, cualquier contrato libre. En ambas, el de TOTAL_DEL_PRODUCTO mas
               cercano. Las filas y contratos que quedan sin pareja se registran con METODO 'SIN_PAR'.
               Procedure ejecutable, escribe solo en TMP_ISR_PAR. Objeto descartable del change
               apt-isr-intelsis-cruce-importes.
  Ultima modificacion: 2026-11-21 (v2: dos pasadas)
*/
  DECLARE VARIABLE V_NRO_FILA INTEGER;
  DECLARE VARIABLE V_COD_PROPUESTA INTEGER;
  DECLARE VARIABLE V_ARTICULO VARCHAR(50);
  DECLARE VARIABLE V_TOTAL DOUBLE PRECISION;
  DECLARE VARIABLE V_COD_CONTRATO INTEGER;
BEGIN
  DELETE FROM TMP_ISR_PAR;

  /* Pasada 1: misma familia de articulo */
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
      INSERT INTO TMP_ISR_PAR (NRO_CORRIDA, NRO_FILA, COD_CONTRATO, METODO)
      VALUES (:P_NRO_CORRIDA, :V_NRO_FILA, :V_COD_CONTRATO, 'ARTICULO');
  END

  /* Pasada 2: filas sin pareja, cualquier contrato libre de la propuesta */
  FOR
    SELECT I.NRO_FILA, MC.COD_PROPUESTA, COALESCE(I.TOTAL_DEL_PRODUCTO, 0)
    FROM TMP_ISR_INTELSIS I
    INNER JOIN MIG_CONTRATO MC ON MC.ID = I.MIG_ID
    WHERE EXISTS (SELECT 1 FROM TMP_COBROS_ACT_RES R WHERE R.COD_PROPUESTA = MC.COD_PROPUESTA)
      AND NOT EXISTS (SELECT 1 FROM TMP_ISR_PAR P WHERE P.NRO_FILA = I.NRO_FILA)
    ORDER BY MC.COD_PROPUESTA, I.NRO_FILA
    INTO :V_NRO_FILA, :V_COD_PROPUESTA, :V_TOTAL
  DO
  BEGIN
    V_COD_CONTRATO = NULL;

    SELECT FIRST 1 R.COD_CONTRATO
    FROM TMP_COBROS_ACT_RES R
    WHERE R.COD_PROPUESTA = :V_COD_PROPUESTA
      AND NOT EXISTS (SELECT 1 FROM TMP_ISR_PAR P WHERE P.COD_CONTRATO = R.COD_CONTRATO)
    ORDER BY ABS(COALESCE(R.TOTAL_DEL_PRODUCTO, 0) - :V_TOTAL), R.COD_CONTRATO
    INTO :V_COD_CONTRATO;

    INSERT INTO TMP_ISR_PAR (NRO_CORRIDA, NRO_FILA, COD_CONTRATO, METODO)
    VALUES (:P_NRO_CORRIDA, :V_NRO_FILA, :V_COD_CONTRATO, IIF(:V_COD_CONTRATO IS NULL, 'SIN_PAR', 'SOLO_TOTAL'));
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
