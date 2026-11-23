/*
  Change: apt-isr-intelsis-cruce-importes (task 4.1 - caso 3: abonos asignados a otro anio)
  Base destino: tepic-prod. NO es un script de db-scripts/. Lo corre el desarrollador en IBExpert.
  6 sentencias. Solo escribe en TMP_ABONOS_MIG_CUOTA y TMP_ABONOS_MIG_DELTA (scripts 11).
  Hacer COMMIT despues de la sentencia 1 (ALTER) y de la 3 (DROP), antes de seguir.
  Por que: en Intelisis el Cobro aplica el documento completo y la bonificacion entra aparte como
  Nota Credito (credito 118000, cuota 1: Cobro 1.986,88 + NC 99,34; JK y el Excel informan el neto
  1.887,54). El script 11 comparaba los cobros brutos contra el neto de JK.
  1-2. Agrega a TMP_ABONOS_MIG_CUOTA las Notas Credito por anio del movimiento (NC_*), divididas por
       la cantidad de PAGO de la cuota igual que I_*.
  3-6. Rearma TMP_ABONOS_MIG_DELTA por contrato, con abonos netos (I - NC) contra JK:
       D_*_ANIO: solo cuotas en las que lo cobrado hasta 2025 coincide (menos de 0,05) entre
                 Intelisis neto y JK (JK_LE24 + JK_25 + JK_SIN_FECHA) y difiere el reparto por anio
                 (caso 3: 3a pago en partes en anios distintos, 3b parcial fechado con la emision).
       D_*_TODO: cualquier diferencia de 0,05 o mas por anio (incluye diferencias de importe).
  Inverso: los DROP de 99-tmp-drop (TMP_ABONOS_MIG_DELTA, TMP_ABONOS_MIG_CUOTA).
*/

ALTER TABLE TMP_ABONOS_MIG_CUOTA
  ADD NC_LE24 DOUBLE PRECISION DEFAULT 0,
  ADD NC_25   DOUBLE PRECISION DEFAULT 0,
  ADD NC_POST DOUBLE PRECISION DEFAULT 0;

MERGE INTO TMP_ABONOS_MIG_CUOTA T
USING (
  SELECT A.COD_CREDITO, A.CUOTA,
    SUM(IIF(A.ANIO_MOV <= 2024, A.IMPORTE, 0)) / COUNT(DISTINCT A.PAGO) NC_LE24,
    SUM(IIF(A.ANIO_MOV = 2025, A.IMPORTE, 0)) / COUNT(DISTINCT A.PAGO) NC_25,
    SUM(IIF(A.ANIO_MOV >= 2026, A.IMPORTE, 0)) / COUNT(DISTINCT A.PAGO) NC_POST
  FROM TMP_ABONOS_MIG_ANIO A
  WHERE A.MOV_APLICA = 'Nota Credito'
  GROUP BY A.COD_CREDITO, A.CUOTA
) S
ON T.COD_CREDITO = S.COD_CREDITO AND T.CUOTA = S.CUOTA
WHEN MATCHED THEN UPDATE SET T.NC_LE24 = S.NC_LE24, T.NC_25 = S.NC_25, T.NC_POST = S.NC_POST;

DROP TABLE TMP_ABONOS_MIG_DELTA;

CREATE TABLE TMP_ABONOS_MIG_DELTA (
  COD_CONTRATO     INTEGER,
  CUOTAS_ANIO      INTEGER,
  D_ANT_ANIO       DOUBLE PRECISION,
  D_ACT_ANIO       DOUBLE PRECISION,
  CUOTAS_TODO      INTEGER,
  D_ANT_TODO       DOUBLE PRECISION,
  D_ACT_TODO       DOUBLE PRECISION
);

INSERT INTO TMP_ABONOS_MIG_DELTA (COD_CONTRATO, CUOTAS_ANIO, D_ANT_ANIO, D_ACT_ANIO, CUOTAS_TODO,
  D_ANT_TODO, D_ACT_TODO)
SELECT Q.COD_CONTRATO,
  SUM(IIF(ABS((Q.I_LE24 - COALESCE(Q.NC_LE24, 0) + Q.I_25 - COALESCE(Q.NC_25, 0))
              - (Q.JK_LE24 + Q.JK_25 + Q.JK_SIN_FECHA)) < 0.05
          AND ABS(Q.I_LE24 - COALESCE(Q.NC_LE24, 0) - Q.JK_LE24) >= 0.05, 1, 0)),
  SUM(IIF(ABS((Q.I_LE24 - COALESCE(Q.NC_LE24, 0) + Q.I_25 - COALESCE(Q.NC_25, 0))
              - (Q.JK_LE24 + Q.JK_25 + Q.JK_SIN_FECHA)) < 0.05
          AND ABS(Q.I_LE24 - COALESCE(Q.NC_LE24, 0) - Q.JK_LE24) >= 0.05,
          Q.I_LE24 - COALESCE(Q.NC_LE24, 0) - Q.JK_LE24, 0)),
  SUM(IIF(ABS((Q.I_LE24 - COALESCE(Q.NC_LE24, 0) + Q.I_25 - COALESCE(Q.NC_25, 0))
              - (Q.JK_LE24 + Q.JK_25 + Q.JK_SIN_FECHA)) < 0.05
          AND ABS(Q.I_25 - COALESCE(Q.NC_25, 0) - Q.JK_25) >= 0.05,
          Q.I_25 - COALESCE(Q.NC_25, 0) - Q.JK_25, 0)),
  SUM(IIF(ABS(Q.I_LE24 - COALESCE(Q.NC_LE24, 0) - Q.JK_LE24) >= 0.05
          OR ABS(Q.I_25 - COALESCE(Q.NC_25, 0) - Q.JK_25) >= 0.05, 1, 0)),
  SUM(IIF(ABS(Q.I_LE24 - COALESCE(Q.NC_LE24, 0) - Q.JK_LE24) >= 0.05,
          Q.I_LE24 - COALESCE(Q.NC_LE24, 0) - Q.JK_LE24, 0)),
  SUM(IIF(ABS(Q.I_25 - COALESCE(Q.NC_25, 0) - Q.JK_25) >= 0.05,
          Q.I_25 - COALESCE(Q.NC_25, 0) - Q.JK_25, 0))
FROM TMP_ABONOS_MIG_CUOTA Q
GROUP BY Q.COD_CONTRATO;

CREATE INDEX IX_TMP_ABONOS_MIG_DELTA ON TMP_ABONOS_MIG_DELTA (COD_CONTRATO);
