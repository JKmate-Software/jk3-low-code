/*
  Change: apt-isr-intelsis-cruce-importes (design D6, task 4.1/4.2 - causa 2: cuotas migradas infladas)
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/.
  Requiere ok explicito del desarrollador. 4 sentencias. Solo escribe en la tabla nueva
  TMP_CUOTAS_INFLADAS: no modifica CUOTAS (la correccion va en un script aparte, con su rollback).
  Contenido: foto de las cuotas de los creditos del reporte (TMP_COBROS_ACT_RES, ventas < 2026) cuyo
  MONTO supera en 1 o mas a su documento de Intelisis (MIG_CXC via CUOTAS.ID_MIG, (IMPORTE +
  IMPUESTOS) / 10000, porque MIG_CXC tambien esta x10.000). Se guardan todas, con indicadores de por
  que alguna no se corregiria, y el monto propuesto:
    - MONTO_NUEVO = SALDO_ANTERIOR si difiere en menos de 1 del documento de Intelisis (el credito
      vuelve a sumar exactamente el total del comprobante); si no, el documento redondeado a 2
      decimales. REGLA indica cual se uso.
    - CORREGIR = 1 solo si: pagada (FECHA_RENDICION o FECHA_PAGO) hasta el 31/12/2025 (decision del
      desarrollador 2026-11-20), sin vinculo con fondos/recibos/imputacion/referencia de cobro y con
      un solo pago (PAGO) en esa cuota.
  Se arma en pasos (un recorrido de CUOTAS por credito del reporte y despues UPDATEs sobre la tabla
  chica) para no repetir el NOT EXISTS sobre CUOTAS por cada fila (la consulta unica no terminaba).
  Inverso: DROP TABLE TMP_CUOTAS_INFLADAS; (incluido en 99-tmp-drop.sql).
  Ejecucion por MCP: una sentencia por llamada a execute-query, en este orden.
*/

CREATE TABLE TMP_CUOTAS_INFLADAS (
  COD_CREDITO      INTEGER NOT NULL,
  CUOTA            INTEGER NOT NULL,
  PAGO             INTEGER NOT NULL,
  COD_CONTRATO     INTEGER,
  COD_PROPUESTA    INTEGER,
  ID_MIG           INTEGER,
  MONTO            DOUBLE PRECISION,
  CAPITAL          DOUBLE PRECISION,
  DESCUENTO        DOUBLE PRECISION,
  TOTAL            DOUBLE PRECISION,
  SALDO_ANTERIOR   DOUBLE PRECISION,
  MONTO_CXC        DOUBLE PRECISION,
  FECHA_PAGO       DATE,
  FECHA_RENDICION  DATE,
  PAGADA_HASTA_2025 SMALLINT,
  CON_VINCULOS     SMALLINT,
  VARIOS_PAGOS     SMALLINT,
  REGLA            VARCHAR(10),
  MONTO_NUEVO      DOUBLE PRECISION,
  CORREGIR         SMALLINT
);

INSERT INTO TMP_CUOTAS_INFLADAS (COD_CREDITO, CUOTA, PAGO, COD_CONTRATO, COD_PROPUESTA, ID_MIG, MONTO,
  CAPITAL, DESCUENTO, TOTAL, SALDO_ANTERIOR, MONTO_CXC, FECHA_PAGO, FECHA_RENDICION, PAGADA_HASTA_2025,
  CON_VINCULOS, VARIOS_PAGOS, REGLA, MONTO_NUEVO, CORREGIR)
SELECT C.COD_CREDITO, C.CUOTA, C.PAGO, R.COD_CONTRATO, R.COD_PROPUESTA, C.ID_MIG, C.MONTO,
  C.CAPITAL, C.DESCUENTO, C.TOTAL, C.SALDO_ANTERIOR,
  (COALESCE(X.IMPORTE, 0) + COALESCE(X.IMPUESTOS, 0)) / 10000,
  C.FECHA_PAGO, C.FECHA_RENDICION,
  IIF(COALESCE(C.FECHA_RENDICION, C.FECHA_PAGO) <= '2025-12-31', 1, 0),
  IIF(C.COD_MOVIMIENTO_FONDO IS NOT NULL OR C.NRO_REC IS NOT NULL OR C.RECIBO IS NOT NULL
      OR C.NRO_COMPROBANTE_IMPUTACION IS NOT NULL OR C.COD_REFERENCIA_COBRO IS NOT NULL, 1, 0),
  0, NULL, NULL, 0
FROM TMP_COBROS_ACT_RES R
INNER JOIN CUOTAS C ON C.COD_CREDITO = R.COD_CREDITO AND C.ANULADO <> 1
INNER JOIN MIG_CXC X ON X.ID = C.ID_MIG
WHERE R.FECHA < '2026-01-01'
  AND C.MONTO >= (COALESCE(X.IMPORTE, 0) + COALESCE(X.IMPUESTOS, 0)) / 10000 + 1;

UPDATE TMP_CUOTAS_INFLADAS T
SET T.VARIOS_PAGOS = 1
WHERE EXISTS (SELECT 1 FROM CUOTAS C3
              WHERE C3.COD_CREDITO = T.COD_CREDITO AND C3.CUOTA = T.CUOTA
                AND C3.PAGO <> T.PAGO AND C3.ANULADO <> 1);

UPDATE TMP_CUOTAS_INFLADAS T
SET T.REGLA = IIF(ABS(T.SALDO_ANTERIOR - T.MONTO_CXC) < 1, 'SALDO_ANT', 'CXC'),
    T.MONTO_NUEVO = IIF(ABS(T.SALDO_ANTERIOR - T.MONTO_CXC) < 1, T.SALDO_ANTERIOR, ROUND(T.MONTO_CXC, 2)),
    T.CORREGIR = IIF(T.PAGADA_HASTA_2025 = 1 AND T.CON_VINCULOS = 0 AND T.VARIOS_PAGOS = 0, 1, 0);
