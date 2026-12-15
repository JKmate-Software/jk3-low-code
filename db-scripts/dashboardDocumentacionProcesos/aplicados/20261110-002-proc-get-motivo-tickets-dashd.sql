-- Tarea JKmate #6745 -- SP/WS reales para panel Motivo de los tickets (Dashboard Doc. Procesos)
-- Change OpenSpec: ba-panel-motivo-tickets-real
--
-- Alimenta HTMLBOX_PANEL_MOTIVO_TICKETS (abm/dashboardDocumentacionProcesos), hoy con una barra de
-- 4 segmentos y su leyenda hardcodeados en el HTML del control. Reemplaza ese contenido por la
-- distribucion real de RECLAMOS agrupados por COD_TIPO_TICKET / TIPOS_TICKET.DESCRIPCION, para el
-- periodo elegido en un selector propio del panel (Esta semana / Este mes / Todos).
--
-- P_PERIODO VARCHAR(10) con valores 'SEMANA' / 'MES' / 'TODOS' (en vez de 3 SPs o fechas calculadas
-- en JS, ver design.md): el calculo de "lunes de esta semana" / "dia 1 de este mes" queda en el SP.
-- - 'SEMANA': desde el lunes de la semana calendario actual hasta hoy (NO "ultimos 7 dias").
-- - 'MES': desde el dia 1 del mes calendario actual hasta hoy (NO "ultimos 30 dias").
-- - 'TODOS' (o cualquier otro valor): sin filtro de fecha.
-- Filtra sobre RECLAMOS.FECHA_HORA (fecha de creacion del ticket), nunca sobre FECHA_HORA_AUDITO
-- (fecha de la ultima auditoria/actualizacion, columna separada y nullable).
--
-- Agrupa directamente por RECLAMOS.COD_TIPO_TICKET (SMALLINT DEFAULT 9, siempre con valor --
-- confirmado con query_database que no hay NULLs -- por eso no hace falta filtrar ni excluir por
-- COD_PROCESO_SISTEMA) y por TIPOS_TICKET.DESCRIPCION. Devuelve tantas filas como tipos de ticket
-- con datos haya en el periodo (sin forzar un numero fijo de filas/segmentos).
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
    SELECT R.COD_TIPO_TICKET, T.DESCRIPCION, COUNT(*)
    FROM RECLAMOS R
    JOIN TIPOS_TICKET T ON T.COD_TIPO_TICKET = R.COD_TIPO_TICKET
    WHERE :V_FECHA_DESDE IS NULL OR R.FECHA_HORA >= :V_FECHA_DESDE
    GROUP BY R.COD_TIPO_TICKET, T.DESCRIPCION
    ORDER BY 3 DESC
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
