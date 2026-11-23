/*
  Change: apt-isr-intelsis-cruce-importes (task 4.1 - caso 3: abonos asignados a otro anio)
  Base destino: tepic-prod. NO es un script de db-scripts/. Lo corre el desarrollador en IBExpert.
  3 sentencias. Solo escribe en la tabla nueva TMP_ABONOS_MIG_CONTRATO.
  Contenido: agrega TMP_ABONOS_MIG_ANIO (script 09) por contrato y grupo de movimiento, separando
  lo aplicado a cada documento segun el anio que le da JK (ANIO_JK, de FECHA_RENDICION/FECHA_PAGO;
  NULL = cuota no pagada en JK) y el anio del movimiento de Intelisis (ANIO_MOV).
    GRUPO: ABONO = Cobro / Aplicacion / Documento; NC = Nota Credito; OTRO = el resto (Endoso,
    Reasignacion).
    Columnas JKa_MOVb: importe con ANIO_JK en a y ANIO_MOV en b (LE24 = hasta 2024, 26 = 2026 o
    posterior, NULL = cuota sin pagar en JK). Las combinaciones de igual anio van en MISMO_ANIO.
  Tabla chica (una fila por contrato y grupo) con indice, para cruzarla con TMP_CRUCE_IMP_HIST sin
  recalcular el agregado por fila (la consulta directa supero el limite de 30 min del MCP).
  Nota: TMP_ABONOS_MIG_ANIO.IMPORTE quedo truncado a 2 decimales (SUM(IMPORTE) / 10000 con IMPORTE
  escala 2): hasta 0,01 menos por fila. No afecta la deteccion de corrimientos de $1 o mas.
  Inverso: DROP TABLE TMP_ABONOS_MIG_CONTRATO; (agregar a 99-tmp-drop.sql junto con la del 09).
*/

CREATE TABLE TMP_ABONOS_MIG_CONTRATO (
  COD_CONTRATO     INTEGER,
  COD_PROPUESTA    INTEGER,
  GRUPO            VARCHAR(5) NOT NULL,
  MISMO_ANIO       DOUBLE PRECISION,
  JKLE24_MOV25     DOUBLE PRECISION,
  JKLE24_MOV26     DOUBLE PRECISION,
  JK25_MOVLE24     DOUBLE PRECISION,
  JK25_MOV26       DOUBLE PRECISION,
  JK26_MOVLE24     DOUBLE PRECISION,
  JK26_MOV25       DOUBLE PRECISION,
  JKNULL_MOVLE24   DOUBLE PRECISION,
  JKNULL_MOV25     DOUBLE PRECISION,
  JKNULL_MOV26     DOUBLE PRECISION,
  TOTAL            DOUBLE PRECISION
);

INSERT INTO TMP_ABONOS_MIG_CONTRATO (COD_CONTRATO, COD_PROPUESTA, GRUPO, MISMO_ANIO, JKLE24_MOV25,
  JKLE24_MOV26, JK25_MOVLE24, JK25_MOV26, JK26_MOVLE24, JK26_MOV25, JKNULL_MOVLE24, JKNULL_MOV25,
  JKNULL_MOV26, TOTAL)
SELECT A.COD_CONTRATO, MAX(A.COD_PROPUESTA),
  IIF(A.MOV_APLICA IN ('Cobro', 'Aplicacion', 'Documento'), 'ABONO',
      IIF(A.MOV_APLICA = 'Nota Credito', 'NC', 'OTRO')),
  SUM(IIF(A.ANIO_JK IS NOT NULL AND (A.ANIO_JK = A.ANIO_MOV OR (A.ANIO_JK <= 2024 AND A.ANIO_MOV <= 2024)
          OR (A.ANIO_JK >= 2026 AND A.ANIO_MOV >= 2026)), A.IMPORTE, 0)),
  SUM(IIF(A.ANIO_JK <= 2024 AND A.ANIO_MOV = 2025, A.IMPORTE, 0)),
  SUM(IIF(A.ANIO_JK <= 2024 AND A.ANIO_MOV >= 2026, A.IMPORTE, 0)),
  SUM(IIF(A.ANIO_JK = 2025 AND A.ANIO_MOV <= 2024, A.IMPORTE, 0)),
  SUM(IIF(A.ANIO_JK = 2025 AND A.ANIO_MOV >= 2026, A.IMPORTE, 0)),
  SUM(IIF(A.ANIO_JK >= 2026 AND A.ANIO_MOV <= 2024, A.IMPORTE, 0)),
  SUM(IIF(A.ANIO_JK >= 2026 AND A.ANIO_MOV = 2025, A.IMPORTE, 0)),
  SUM(IIF(A.ANIO_JK IS NULL AND A.ANIO_MOV <= 2024, A.IMPORTE, 0)),
  SUM(IIF(A.ANIO_JK IS NULL AND A.ANIO_MOV = 2025, A.IMPORTE, 0)),
  SUM(IIF(A.ANIO_JK IS NULL AND A.ANIO_MOV >= 2026, A.IMPORTE, 0)),
  SUM(A.IMPORTE)
FROM TMP_ABONOS_MIG_ANIO A
GROUP BY A.COD_CONTRATO,
  IIF(A.MOV_APLICA IN ('Cobro', 'Aplicacion', 'Documento'), 'ABONO',
      IIF(A.MOV_APLICA = 'Nota Credito', 'NC', 'OTRO'));

CREATE INDEX IX_TMP_ABONOS_MIG_CONT ON TMP_ABONOS_MIG_CONTRATO (COD_CONTRATO);
