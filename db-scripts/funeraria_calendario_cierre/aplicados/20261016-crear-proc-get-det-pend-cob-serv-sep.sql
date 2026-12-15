-- Tarea JKmate #6370 - Modal con detalle de servicios en deuda desde el recuadro
-- "Pendiente de cobro" de abm/funeraria_calendario_cierre.
--
-- Complementa a PROC_GET_RECAUDACION_SERV_SEP (que solo devuelve TOTAL_PENDIENTE_COBRO agregado)
-- devolviendo una fila por COD_SERVICIO_SEPELIO con el detalle de lo que compone ese pendiente
-- histórico. Replica exactamente la misma condición de "pendiente" que ya usa
-- PROC_GET_RECAUDACION_SERV_SEP (ver db-scripts/funeraria_calendario_cierre/aplicados/
-- 20261016-optimizar-proc-get-recaudacion-serv-sep.sql):
--   - Comprobantes directos (sin crédito) con PENDIENTE = 1.
--   - Cuotas de créditos asociados, no anuladas, sin FECHA_PAGO ni FECHA_RENDICION.
-- La suma de MONTO de todas las filas devueltas para una misma fecha de referencia debe coincidir
-- con TOTAL_PENDIENTE_COBRO de PROC_GET_RECAUDACION_SERV_SEP (ver spec de
-- funeraria_calendario_cierre/detalle-pendiente-cobro).
CREATE OR ALTER PROCEDURE PROC_GET_DET_PEND_COB_SERV_SEP (
    P_FECHA_REFERENCIA DATE
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_SERVICIO_SEPELIO INTEGER,
    CODIGO VARCHAR(10),
    FECHA_INICIO DATE,
    FALLECIDO VARCHAR(210),
    MONTO NUMERIC(18, 3)
)
AS
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = '';

  FOR
    SELECT
        DET.COD_SERVICIO_SEPELIO,
        S.CODIGO,
        S.FECHA,
        (SELECT FIRST 1 E.APELLIDO_NOMBRE
         FROM SERVICIOS_SEPELIOS_EXTINTOS SSEX
         JOIN EXTINTOS E ON E.COD_EXTINTO = SSEX.COD_EXTINTO
         WHERE SSEX.COD_SERVICIO_SEPELIO = DET.COD_SERVICIO_SEPELIO),
        SUM(DET.MONTO_PENDIENTE)
    FROM (
        -- Comprobantes directos pendientes (sin crédito asociado)
        SELECT SSE_DIST.COD_SERVICIO_SEPELIO, C.TOTAL AS MONTO_PENDIENTE
        FROM (SELECT DISTINCT COD_SERVICIO_SEPELIO, COD_TALONARIO, NRO_COMPROBANTE
              FROM SERVICIO_SEPELIO_ENTIDADES) SSE_DIST
        JOIN COMPROBANTES C
            ON C.COD_TALONARIO = SSE_DIST.COD_TALONARIO AND C.NRO_COMPROBANTE = SSE_DIST.NRO_COMPROBANTE
        WHERE C.ANULADO = 0 AND C.COD_CREDITO IS NULL AND C.PENDIENTE = 1

        UNION ALL

        -- Cuotas impagas de créditos asociados a un comprobante del servicio
        SELECT SSE_DIST.COD_SERVICIO_SEPELIO, CU.TOTAL AS MONTO_PENDIENTE
        FROM (SELECT DISTINCT COD_SERVICIO_SEPELIO, COD_TALONARIO, NRO_COMPROBANTE
              FROM SERVICIO_SEPELIO_ENTIDADES) SSE_DIST
        JOIN COMPROBANTES C
            ON C.COD_TALONARIO = SSE_DIST.COD_TALONARIO AND C.NRO_COMPROBANTE = SSE_DIST.NRO_COMPROBANTE
        JOIN CUOTAS CU ON CU.COD_CREDITO = C.COD_CREDITO
        WHERE C.ANULADO = 0 AND CU.ANULADO = 0 AND CU.FECHA_PAGO IS NULL AND CU.FECHA_RENDICION IS NULL
    ) DET
    JOIN SERVICIO_SEPELIO S ON S.COD_SERVICIO_SEPELIO = DET.COD_SERVICIO_SEPELIO
    GROUP BY DET.COD_SERVICIO_SEPELIO, S.CODIGO, S.FECHA
    INTO :COD_SERVICIO_SEPELIO, :CODIGO, :FECHA_INICIO, :FALLECIDO, :MONTO
  DO
  BEGIN
    SUSPEND;
  END
END
