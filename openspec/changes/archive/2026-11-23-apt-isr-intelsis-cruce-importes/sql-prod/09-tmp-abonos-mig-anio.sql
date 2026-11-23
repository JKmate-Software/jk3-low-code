/*
  Change: apt-isr-intelsis-cruce-importes (task 4.1 - caso 3: abonos asignados a otro anio)
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/.
  Requiere ok explicito del desarrollador. 2 sentencias. Solo escribe en la tabla nueva
  TMP_ABONOS_MIG_ANIO: no modifica CUOTAS ni MIG_*.
  Motivo: JK asigna el anio del abono por CUOTAS.FECHA_RENDICION, y la migracion dejo un solo PAGO por
  documento de Intelisis con la fecha del ultimo cobro. El Excel reparte cada documento por la fecha
  de cada cobro que lo aplico (MIG_CXCD -> cabecera MIG_CXC). Ej. BR2013 (credito 114951, cuota 172,
  documento BR600040): 37,0757 cobrados el 16/12/2024 (BR137914) y 0,21 el 13/01/2025 (BR140554);
  JK pone los 37,29 en 2025.
  Contenido: por cada cuota migrada (CUOTAS.ID_MIG) de los creditos del reporte (TMP_COBROS_ACT_RES,
  ventas < 2026), lo aplicado al documento por cada movimiento CONCLUIDO de Intelisis, agrupado por
  tipo de movimiento (Cobro / Aplicacion / Nota Credito...) y anio de FECHAEMISION del movimiento.
  IMPORTE de MIG_CXCD esta x10.000 (igual que MIG_CXC/MIG_VENTA): se divide al cargar.
  MIG_CXCD no tiene indice por APLICAID: el join se resuelve con un solo recorrido (hash join); por
  eso se materializa una vez en vez de consultarlo en cada analisis.
  Inverso: DROP TABLE TMP_ABONOS_MIG_ANIO; (agregar a 99-tmp-drop.sql).
  Ejecucion por MCP: una sentencia por llamada a execute-query, en este orden.
*/

CREATE TABLE TMP_ABONOS_MIG_ANIO (
  COD_CREDITO      INTEGER NOT NULL,
  CUOTA            INTEGER NOT NULL,
  PAGO             INTEGER NOT NULL,
  COD_CONTRATO     INTEGER,
  COD_PROPUESTA    INTEGER,
  ID_MIG           INTEGER,
  MONTO            DOUBLE PRECISION,
  DESCUENTO        DOUBLE PRECISION,
  ANIO_JK          INTEGER,
  MOV_APLICA       VARCHAR(20),
  ANIO_MOV         INTEGER,
  CANT_MOV         INTEGER,
  IMPORTE          DOUBLE PRECISION
);

INSERT INTO TMP_ABONOS_MIG_ANIO (COD_CREDITO, CUOTA, PAGO, COD_CONTRATO, COD_PROPUESTA, ID_MIG, MONTO,
  DESCUENTO, ANIO_JK, MOV_APLICA, ANIO_MOV, CANT_MOV, IMPORTE)
SELECT C.COD_CREDITO, C.CUOTA, C.PAGO, R.COD_CONTRATO, R.COD_PROPUESTA, C.ID_MIG, C.MONTO,
  C.DESCUENTO, EXTRACT(YEAR FROM COALESCE(C.FECHA_RENDICION, C.FECHA_PAGO)),
  H.MOV, EXTRACT(YEAR FROM H.FECHAEMISION), COUNT(*), SUM(D.IMPORTE) / 10000
FROM TMP_COBROS_ACT_RES R
INNER JOIN CUOTAS C ON C.COD_CREDITO = R.COD_CREDITO AND C.ANULADO <> 1
INNER JOIN MIG_CXC X ON X.ID = C.ID_MIG
INNER JOIN MIG_CXCD D ON D.APLICA = X.MOV AND D.APLICAID = X.MOVID
INNER JOIN MIG_CXC H ON H.ID = D.ID AND H.ESTATUS = 'CONCLUIDO'
WHERE R.FECHA < '2026-01-01'
GROUP BY C.COD_CREDITO, C.CUOTA, C.PAGO, R.COD_CONTRATO, R.COD_PROPUESTA, C.ID_MIG, C.MONTO,
  C.DESCUENTO, EXTRACT(YEAR FROM COALESCE(C.FECHA_RENDICION, C.FECHA_PAGO)),
  H.MOV, EXTRACT(YEAR FROM H.FECHAEMISION);
