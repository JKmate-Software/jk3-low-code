/*
  Change: apt-isr-intelsis-cruce-importes (task 4.2 - ajustes del ejercicio 2025 contra el Excel)
  Base destino: tepic-prod. NO es un script de db-scripts/. Requiere ok explicito del desarrollador.
  2 sentencias, cortas (leen TMP_CRUCE_IMP_HIST por indice). Solo escribe en la tabla nueva
  TMP_ISR_AJUSTES: no modifica tablas del sistema.
  Decision del desarrollador / Contabilidad (2026-11-21): respetar lo que informo el Excel de
  Intelisis para el ejercicio 2025 donde no hay regla que lo explique, con un ajuste por contrato
  cargado una sola vez por script:
    - SALDO_TOTAL: el Excel tomo pagos de enero de 2026 (y otras diferencias sin explicar). Se cargan
      todos los renglones con diferencia de la corrida 13 (3.256) MENOS los de contratos de la
      situacion C (cancelados en JK en enero de 2026, opcion B: JK esta bien): 3.248.
    - IMPORTECANCELACIONSINIVA / IMPORTECANCELACIONIVA / DEVOLUCIONCONTRATOSINIVA /
      DEVOLUCIONCONTRATOIVA: situaciones A y B (opcion A: el Excel informa el importe solo en Abonos).
      Solo los renglones con Excel 0 y JK distinto de 0 (49 + 49 + 34 + 34). No se tocan las 4.530
      cancelaciones que ya coinciden.
  IMPORTE = DIFERENCIA de la corrida 13 (JK - Excel): el SP le resta el ajuste a la columna.
  Esperado: 3.414 filas (3.248 + 49 + 49 + 34 + 34).
  Para el change definitivo de PROC_COBROS_ACT: tabla permanente con esta misma estructura, cargada
  por unica vez; los ajustes de SALDO_TOTAL del ejercicio E se descuentan de los abonos del ejercicio
  E+1 (ya se informaron en E: si no, se pagaria dos veces el impuesto).
  Inverso: DROP TABLE TMP_ISR_AJUSTES; (agregar a 99-tmp-drop.sql, despues del DROP del SP v9).
  Ejecucion por MCP: una sentencia por llamada a execute-query, en este orden.
*/

CREATE TABLE TMP_ISR_AJUSTES (
  COD_CONTRATO     INTEGER NOT NULL,
  EJERCICIO        SMALLINT NOT NULL,
  CONCEPTO         VARCHAR(31) NOT NULL,
  IMPORTE          DOUBLE PRECISION NOT NULL,
  OBSERVACIONES    VARCHAR(200),
  FECHA_ALTA       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT PK_TMP_ISR_AJUSTES PRIMARY KEY (COD_CONTRATO, EJERCICIO, CONCEPTO)
);

INSERT INTO TMP_ISR_AJUSTES (COD_CONTRATO, EJERCICIO, CONCEPTO, IMPORTE, OBSERVACIONES)
SELECT H.COD_CONTRATO, 2025, TRIM(H.COLUMNA), H.DIFERENCIA,
  IIF(TRIM(H.COLUMNA) = 'SALDO_TOTAL',
      'Corrida 13: saldo del Excel de Intelisis (incluye pagos de enero 2026)',
      'Corrida 13: el Excel informa el importe solo en Abonos (Contabilidad, opcion A)')
FROM TMP_CRUCE_IMP_HIST H
WHERE H.NRO_CORRIDA = 13 AND H.NIVEL = 'R' AND H.COD_CONTRATO IS NOT NULL
  AND ((TRIM(H.COLUMNA) = 'SALDO_TOTAL'
        AND NOT EXISTS (SELECT 1 FROM TMP_CRUCE_IMP_HIST C
                        WHERE C.COD_PROPUESTA = H.COD_PROPUESTA AND C.NRO_CORRIDA = 13 AND C.NIVEL = 'R'
                          AND C.COD_CONTRATO = H.COD_CONTRATO
                          AND C.COLUMNA IN ('IMPORTECANCELACIONSINIVA', 'IMPORTECANCELACIONIVA',
                                            'DEVOLUCIONCONTRATOSINIVA', 'DEVOLUCIONCONTRATOIVA')
                          AND C.VALOR_JK = 0 AND C.VALOR_EXCEL <> 0))
    OR (TRIM(H.COLUMNA) IN ('IMPORTECANCELACIONSINIVA', 'IMPORTECANCELACIONIVA',
                            'DEVOLUCIONCONTRATOSINIVA', 'DEVOLUCIONCONTRATOIVA')
        AND H.VALOR_EXCEL = 0 AND H.VALOR_JK <> 0));
