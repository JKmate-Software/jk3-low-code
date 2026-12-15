-- Tarea JKmate #6745 -- SP/WS reales para panel Motivo de los tickets (Dashboard Doc. Procesos)
-- Change OpenSpec: ba-panel-motivo-tickets-real
--
-- v2: corrige PROC_GET_MOTIVO_TICKETS_DASHD (ya aplicado, ver
-- db-scripts/dashboardDocumentacionProcesos/aplicados/20261110-002-proc-get-motivo-tickets-dashd.sql)
-- a pedido explicito del desarrollador durante la implementacion: la v1 solo devolvia los
-- TIPOS_TICKET con datos en el periodo ("tantos segmentos como datos haya"); ahora devuelve SIEMPRE
-- una fila por cada TIPOS_TICKET con ACTIVO = 1 (6 al momento de este change), con CANTIDAD/
-- PORCENTAJE en 0 para los tipos sin tickets en el periodo, para que el panel muestre el catalogo
-- completo (el JS decide si pintar la barra gris de "sin datos" cuando el total del periodo es 0).
--
-- Resto de las reglas sin cambios respecto a v1 (ver header original mas abajo).
--
-- P_PERIODO VARCHAR(10) con valores 'SEMANA' / 'MES' / 'TODOS':
-- - 'SEMANA': desde el lunes de la semana calendario actual hasta hoy (NO "ultimos 7 dias").
-- - 'MES': desde el dia 1 del mes calendario actual hasta hoy (NO "ultimos 30 dias").
-- - 'TODOS' (o cualquier otro valor): sin filtro de fecha.
-- Filtra sobre RECLAMOS.FECHA_HORA (fecha de creacion del ticket), nunca sobre FECHA_HORA_AUDITO.
--
-- Es invocado directamente por el webservice DATASET_PROCEDURE (app externa) -- lleva el contrato
-- RESULTADO SMALLINT / MENSAJE_ERROR VARCHAR(500) en cada fila del SELECTABLE, mas CANTIDAD y
-- PORCENTAJE ya calculados (ROUND(CANTIDAD * 100.0 / total)) para que el JS del panel solo pinte lo
-- que recibe, sin reimplementar la agregacion ni el redondeo.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_MOTIVO_TICKETS_DASHD (
    P_PERIODO VARCHAR(10)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_TIPO_TICKET SMALLINT,
    DESCRIPCION_TIPO_TICKET VARCHAR(50),
    CANTIDAD INTEGER,
    PORCENTAJE INTEGER
)
AS
DECLARE VARIABLE V_FECHA_DESDE DATE;
DECLARE VARIABLE V_TOTAL INTEGER;
BEGIN
  IF (P_PERIODO = 'SEMANA') THEN
    V_FECHA_DESDE = CURRENT_DATE - MOD(EXTRACT(WEEKDAY FROM CURRENT_DATE) + 6, 7);
  ELSE IF (P_PERIODO = 'MES') THEN
    V_FECHA_DESDE = CURRENT_DATE - (EXTRACT(DAY FROM CURRENT_DATE) - 1);
  ELSE
    V_FECHA_DESDE = NULL;

  SELECT COUNT(*)
  FROM RECLAMOS R
  WHERE :V_FECHA_DESDE IS NULL OR R.FECHA_HORA >= :V_FECHA_DESDE
  INTO :V_TOTAL;

  FOR
    SELECT T.COD_TIPO_TICKET, T.DESCRIPCION,
           (SELECT COUNT(*)
            FROM RECLAMOS R
            WHERE R.COD_TIPO_TICKET = T.COD_TIPO_TICKET
              AND (:V_FECHA_DESDE IS NULL OR R.FECHA_HORA >= :V_FECHA_DESDE))
    FROM TIPOS_TICKET T
    WHERE T.ACTIVO = 1
    ORDER BY T.COD_TIPO_TICKET
    INTO :COD_TIPO_TICKET, :DESCRIPCION_TIPO_TICKET, :CANTIDAD
  DO
  BEGIN
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    IF (V_TOTAL > 0) THEN
      PORCENTAJE = CAST(ROUND(CANTIDAD * 100.0 / V_TOTAL) AS INTEGER);
    ELSE
      PORCENTAJE = 0;
    SUSPEND;
  END
END^

SET TERM ; ^
