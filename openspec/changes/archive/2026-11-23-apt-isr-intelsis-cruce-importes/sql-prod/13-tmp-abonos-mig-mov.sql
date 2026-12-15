/*
  Change: apt-isr-intelsis-cruce-importes (task 4.1/4.3 - caso 3: abonos migrados por anio del movimiento)
  Base destino: tepic-prod. NO es un script de db-scripts/. Lo corre el desarrollador en IBExpert.
  8 sentencias. Hacer COMMIT despues de la 1 (DROP) y de la 2 (CREATE TABLE). Solo escribe en la
  tabla TMP_ABONOS_MIG_MOV: no modifica CUOTAS ni MIG_*.

  Version 2 (2026-11-21). La version 1 partia de los movimientos de cobro por H.CONTRATOID y quedo
  incompleta: muchos Cobro/Aplicacion/Nota Credito tienen CONTRATOID NULL (FRE927, propuesta 105448:
  todos; propuesta 105443: la Aplicacion del enganche, 1.000). La simulacion daba -54,7 M en ANT.
  Aca se parte del DOCUMENTO aplicado (X.CONTRATOID = COD_PROPUESTA, por indice) y se buscan los
  movimientos que lo aplican. MIG_CXCD no tiene indice por (APLICA, APLICAID): el join recorre
  MIG_CXCD una vez (hash join), como el script 09 (~3 min). Propuesta 105443: 1.000 + 6.000 + 37.500
  = 44.500, igual que JK.
  Con esta fuente la Nota Credito entra como renglon propio que aplica el documento (positivo): la v6
  la resta. El renglon negativo "APLICA = 'Nota Credito'" dentro del Cobro no entra (su documento es
  la NC, sin CONTRATOID), asi que no hay doble descuento.

  Reemplaza como fuente a TMP_ABONOS_MIG_ANIO (09) / TMP_ABONOS_MIG_CUOTA (11-12), que partian de
  CUOTAS.ID_MIG. Problemas de esa fuente, vistos en la revision de la simulacion sobre la corrida 8:
    a. IMPORTE truncado a 2 decimales (SUM(IMPORTE) / 10000 con IMPORTE escala 2).
    b. Contaba como abono los movimientos 'Documento' que aplican un documento (refinanciaciones), y
       'Endoso' / 'Reasignacion'. Ej. MA6622 (contrato 120602, cuota 8): Documento de 2.854,40 sobre
       un documento ya cobrado; el Excel no lo cuenta.
    c. Algunas cuotas tienen ID_MIG apuntando a un documento de OTRA propuesta (casi siempre la cuota
       0). Ej. contrato 130543 (propuesta 112089), cuota 0 -> documento BR1120380 de la propuesta
       112086. Y cuotas pagadas en JK sin movimiento en Intelisis quedaban afuera de la comparacion.
  Documentos de cada propuesta: MIG_CXC.CONTRATOID = COD_PROPUESTA (verificado en 15 contratos), por
  indice IDX_MIG_CXC2, de cualquier tipo (Documento, FacturaCEst, Factura JDSJ...). Movimiento que lo
  aplica: cabecera por H.ID = D.ID (indice), CONCLUIDO, de tipo Cobro / Aplicacion / Nota Credito /
  Endoso / Reasignacion (sin 'Documento': refinanciaciones). CONTRATOID_MOV = H.CONTRATOID (puede ser
  NULL u otra propuesta; solo informativo).
  Una fila por renglon de MIG_CXCD (sin repetir por PAGO de la cuota). IMPORTE en pesos, sin truncar
  (CAST a DOUBLE PRECISION antes de dividir por 10000).
  COD_CREDITO (= contrato JK, igual que en TMP_COBROS_ACT_RES):
    ORIGEN_CRED 'CUOTA': el documento aplicado esta vinculado (CUOTAS.ID_MIG) a una cuota de un
                         credito de la MISMA propuesta. Si lo esta a varios, el menor (CANT_CRED > 1).
    ORIGEN_CRED 'UNICO': la propuesta tiene un solo contrato en TMP_COBROS_ACT_RES.
    NULL: propuesta con varios contratos y documento sin cuota vinculada. Se informa en la
          verificacion; la v6 no los asigna.
  Tipos de movimiento (MOV): Cobro, Aplicacion, Nota Credito (los que usa la v6: abono = Cobro +
  Aplicacion - Nota Credito) y Endoso, Reasignacion (solo para analisis). Se excluye 'Documento'.
  Inverso: DROP TABLE TMP_ABONOS_MIG_MOV; (agregar a 99-tmp-drop.sql).

  Verificacion (despues de la 7, por MCP):
    SELECT MOV, ORIGEN_CRED, COUNT(*), SUM(IMPORTE) FROM TMP_ABONOS_MIG_MOV GROUP BY 1, 2;
    -- duplicados por documento aplicado con MOV+MOVID repetido:
    SELECT COUNT(*), COUNT(DISTINCT ID_MOV || '-' || RENGLON || '-' || COALESCE(RENGLONSUB, 0))
    FROM TMP_ABONOS_MIG_MOV;
    -- BR2013 (credito 114951): Cobro + Aplicacion - Nota Credito = ANT 6.412,93 / 2025 112,07.
*/

DROP TABLE TMP_ABONOS_MIG_MOV;

CREATE TABLE TMP_ABONOS_MIG_MOV (
  COD_PROPUESTA    INTEGER NOT NULL,
  ID_MOV           INTEGER NOT NULL,
  MOV              VARCHAR(20),
  MOVID            VARCHAR(20),
  FECHA_MOV        DATE,
  ANIO_MOV         INTEGER,
  RENGLON          NUMERIC(18,5),
  RENGLONSUB       INTEGER,
  APLICA           VARCHAR(20),
  APLICAID         VARCHAR(20),
  ID_DOC           INTEGER,
  MOV_DOC          VARCHAR(20),
  CONTRATOID_MOV   INTEGER,
  IMPORTE          DOUBLE PRECISION,
  COD_CREDITO      INTEGER,
  CANT_CRED        INTEGER,
  ORIGEN_CRED      VARCHAR(5)
);

INSERT INTO TMP_ABONOS_MIG_MOV (COD_PROPUESTA, ID_MOV, MOV, MOVID, FECHA_MOV, ANIO_MOV, RENGLON,
  RENGLONSUB, APLICA, APLICAID, ID_DOC, MOV_DOC, CONTRATOID_MOV, IMPORTE)
SELECT X.CONTRATOID, H.ID, H.MOV, H.MOVID, CAST(H.FECHAEMISION AS DATE),
  EXTRACT(YEAR FROM H.FECHAEMISION), D.RENGLON, D.RENGLONSUB, D.APLICA, D.APLICAID, X.ID, X.MOV,
  H.CONTRATOID, CAST(D.IMPORTE AS DOUBLE PRECISION) / 10000
FROM (SELECT DISTINCT R.COD_PROPUESTA FROM TMP_COBROS_ACT_RES R WHERE R.FECHA < '2026-01-01') P
INNER JOIN MIG_CXC X ON X.CONTRATOID = P.COD_PROPUESTA
INNER JOIN MIG_CXCD D ON D.APLICA = X.MOV AND D.APLICAID = X.MOVID
INNER JOIN MIG_CXC H ON H.ID = D.ID AND H.ESTATUS = 'CONCLUIDO'
  AND H.MOV IN ('Cobro', 'Aplicacion', 'Nota Credito', 'Endoso', 'Reasignacion');

CREATE INDEX IX_TMP_ABONOS_MIG_MOV_DOC ON TMP_ABONOS_MIG_MOV (ID_DOC);

CREATE INDEX IX_TMP_ABONOS_MIG_MOV_CRED ON TMP_ABONOS_MIG_MOV (COD_CREDITO, ANIO_MOV);

CREATE INDEX IX_TMP_ABONOS_MIG_MOV_PROP ON TMP_ABONOS_MIG_MOV (COD_PROPUESTA);

MERGE INTO TMP_ABONOS_MIG_MOV T
USING (
  SELECT C.ID_MIG, R.COD_PROPUESTA, MIN(C.COD_CREDITO) COD_CREDITO,
    COUNT(DISTINCT C.COD_CREDITO) CANT_CRED
  FROM TMP_COBROS_ACT_RES R
  INNER JOIN CUOTAS C ON C.COD_CREDITO = R.COD_CREDITO AND C.ID_MIG IS NOT NULL
  WHERE R.FECHA < '2026-01-01'
  GROUP BY C.ID_MIG, R.COD_PROPUESTA
) S
ON T.ID_DOC = S.ID_MIG AND T.COD_PROPUESTA = S.COD_PROPUESTA
WHEN MATCHED THEN UPDATE SET
  T.COD_CREDITO = S.COD_CREDITO, T.CANT_CRED = S.CANT_CRED, T.ORIGEN_CRED = 'CUOTA';

MERGE INTO TMP_ABONOS_MIG_MOV T
USING (
  SELECT R.COD_PROPUESTA, MIN(R.COD_CREDITO) COD_CREDITO
  FROM TMP_COBROS_ACT_RES R
  WHERE R.FECHA < '2026-01-01'
  GROUP BY R.COD_PROPUESTA
  HAVING COUNT(*) = 1
) S
ON T.COD_PROPUESTA = S.COD_PROPUESTA AND T.COD_CREDITO IS NULL
WHEN MATCHED THEN UPDATE SET T.COD_CREDITO = S.COD_CREDITO, T.CANT_CRED = 1, T.ORIGEN_CRED = 'UNICO';
