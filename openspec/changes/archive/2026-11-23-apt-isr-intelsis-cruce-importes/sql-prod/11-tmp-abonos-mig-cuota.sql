/*
  Change: apt-isr-intelsis-cruce-importes (task 4.1 - caso 3: abonos asignados a otro anio)
  Base destino: tepic-prod. NO es un script de db-scripts/. Lo corre el desarrollador en IBExpert.
  7 sentencias. Solo escribe en las tablas nuevas TMP_ABONOS_MIG_CUOTA y TMP_ABONOS_MIG_DELTA.
  Por que: TMP_ABONOS_MIG_ANIO (09) tiene una fila por PAGO, y los pagos hechos en JK despues de la
  migracion (PAGO 2, 2026) heredan el ID_MIG del documento: los cobros de Intelisis quedan repetidos
  en cada PAGO de la cuota. Aca se compara por cuota.
  Dos variantes del caso 3:
    3a. Documento pagado en partes en anios distintos: la migracion dejo un solo PAGO con la fecha
        del ultimo cobro (BR2013, credito 114951, cuota 172).
    3b. Documento PENDIENTE al migrar con un cobro parcial: la migracion dejo ese parcial como
        PAGO 1 con la FECHAEMISION del documento (credito 114153, cuota 25: 1,77 cobrados en 2025,
        fechados 16/01/2021).
  TMP_ABONOS_MIG_CUOTA, por cuota migrada de los creditos del reporte:
    I_*  = cobrado en Intelisis (grupo ABONO: Cobro / Aplicacion / Documento, CONCLUIDO) por anio
           del movimiento. Se divide por la cantidad de PAGO de la cuota para deshacer la repeticion.
    JK_* = lo que informa JK por anio de FECHA_RENDICION (o FECHA_PAGO), MONTO - DESCUENTO (abonos
           netos, igual que TMP_PROC_COBROS_ACT v5). POST = 2026 o posterior (pagos hechos en JK).
  TMP_ABONOS_MIG_DELTA, por contrato: lo que cambiaria cada columna de abonos si el anio se tomara de
  los cobros de Intelisis (solo cuotas con 0,05 o mas de diferencia en el anio, para no arrastrar el
  truncado a 2 decimales de TMP_ABONOS_MIG_ANIO).
  Inverso: DROP TABLE TMP_ABONOS_MIG_DELTA; DROP TABLE TMP_ABONOS_MIG_CUOTA; (agregar a 99-tmp-drop).
*/

CREATE TABLE TMP_ABONOS_MIG_CUOTA (
  COD_CREDITO      INTEGER NOT NULL,
  CUOTA            INTEGER NOT NULL,
  COD_CONTRATO     INTEGER,
  CANT_PAGOS       INTEGER,
  I_LE24           DOUBLE PRECISION,
  I_25             DOUBLE PRECISION,
  I_POST           DOUBLE PRECISION,
  JK_LE24          DOUBLE PRECISION,
  JK_25            DOUBLE PRECISION,
  JK_POST          DOUBLE PRECISION,
  JK_SIN_FECHA     DOUBLE PRECISION
);

INSERT INTO TMP_ABONOS_MIG_CUOTA (COD_CREDITO, CUOTA, COD_CONTRATO, CANT_PAGOS, I_LE24, I_25, I_POST,
  JK_LE24, JK_25, JK_POST, JK_SIN_FECHA)
SELECT A.COD_CREDITO, A.CUOTA, MAX(A.COD_CONTRATO), COUNT(DISTINCT A.PAGO),
  SUM(IIF(A.ANIO_MOV <= 2024, A.IMPORTE, 0)) / COUNT(DISTINCT A.PAGO),
  SUM(IIF(A.ANIO_MOV = 2025, A.IMPORTE, 0)) / COUNT(DISTINCT A.PAGO),
  SUM(IIF(A.ANIO_MOV >= 2026, A.IMPORTE, 0)) / COUNT(DISTINCT A.PAGO),
  0, 0, 0, 0
FROM TMP_ABONOS_MIG_ANIO A
WHERE A.MOV_APLICA IN ('Cobro', 'Aplicacion', 'Documento')
GROUP BY A.COD_CREDITO, A.CUOTA;

CREATE INDEX IX_TMP_ABONOS_MIG_CUOTA ON TMP_ABONOS_MIG_CUOTA (COD_CREDITO, CUOTA);

MERGE INTO TMP_ABONOS_MIG_CUOTA T
USING (
  SELECT C.COD_CREDITO, C.CUOTA,
    SUM(IIF(EXTRACT(YEAR FROM COALESCE(C.FECHA_RENDICION, C.FECHA_PAGO)) <= 2024,
            C.MONTO - COALESCE(C.DESCUENTO, 0), 0)) JK_LE24,
    SUM(IIF(EXTRACT(YEAR FROM COALESCE(C.FECHA_RENDICION, C.FECHA_PAGO)) = 2025,
            C.MONTO - COALESCE(C.DESCUENTO, 0), 0)) JK_25,
    SUM(IIF(EXTRACT(YEAR FROM COALESCE(C.FECHA_RENDICION, C.FECHA_PAGO)) >= 2026,
            C.MONTO - COALESCE(C.DESCUENTO, 0), 0)) JK_POST,
    SUM(IIF(COALESCE(C.FECHA_RENDICION, C.FECHA_PAGO) IS NULL,
            C.MONTO - COALESCE(C.DESCUENTO, 0), 0)) JK_SIN_FECHA
  FROM TMP_COBROS_ACT_RES R
  INNER JOIN CUOTAS C ON C.COD_CREDITO = R.COD_CREDITO AND C.ANULADO <> 1 AND C.ID_MIG IS NOT NULL
  WHERE R.FECHA < '2026-01-01'
  GROUP BY C.COD_CREDITO, C.CUOTA
) S
ON T.COD_CREDITO = S.COD_CREDITO AND T.CUOTA = S.CUOTA
WHEN MATCHED THEN UPDATE SET
  T.JK_LE24 = S.JK_LE24, T.JK_25 = S.JK_25, T.JK_POST = S.JK_POST, T.JK_SIN_FECHA = S.JK_SIN_FECHA;

CREATE TABLE TMP_ABONOS_MIG_DELTA (
  COD_CONTRATO     INTEGER,
  CUOTAS_DIF_LE24  INTEGER,
  CUOTAS_DIF_25    INTEGER,
  D_ANT            DOUBLE PRECISION,
  D_ACT            DOUBLE PRECISION
);

INSERT INTO TMP_ABONOS_MIG_DELTA (COD_CONTRATO, CUOTAS_DIF_LE24, CUOTAS_DIF_25, D_ANT, D_ACT)
SELECT Q.COD_CONTRATO,
  SUM(IIF(ABS(Q.I_LE24 - Q.JK_LE24) >= 0.05, 1, 0)),
  SUM(IIF(ABS(Q.I_25 - Q.JK_25) >= 0.05, 1, 0)),
  SUM(IIF(ABS(Q.I_LE24 - Q.JK_LE24) >= 0.05, Q.I_LE24 - Q.JK_LE24, 0)),
  SUM(IIF(ABS(Q.I_25 - Q.JK_25) >= 0.05, Q.I_25 - Q.JK_25, 0))
FROM TMP_ABONOS_MIG_CUOTA Q
GROUP BY Q.COD_CONTRATO;

CREATE INDEX IX_TMP_ABONOS_MIG_DELTA ON TMP_ABONOS_MIG_DELTA (COD_CONTRATO);
