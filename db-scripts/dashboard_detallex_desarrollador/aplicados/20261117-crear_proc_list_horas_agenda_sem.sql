/*
Nombre: PROC_LIST_HORAS_AGENDA_SEM
Descripción: Listado de horas reales de agenda (atención de tickets vs. tareas del backlog) por
             semana, para el panel "Horas por semana" de abm/dashboardDetallexDesarrollador (change
             OpenSpec ba-horas-por-semana-dashboard-desarrollador). Recibe P_COD_DESARROLLADOR y
             P_CANT_SEMANAS, y devuelve una fila por semana (la más antigua primero, terminando en
             la semana actual) con el lunes de esa semana y las horas discriminadas.

             Esquema de agenda confirmado reutilizando el mismo criterio ya aprobado en
             PROC_GET_RESUMEN_DASH_X_DES (db-scripts/dashboard_detallex_desarrollador/aplicados/
             20261117-crear_proc_get_resumen_dash_x_des.sql): EVENTOS.COD_USUARIO_CREADOR (resuelto
             desde USUARIOS.COD_DESARROLLADOR) con FECHA_HASTA no nulo son horas de agenda; se
             discriminan por EVENTOS.COD_RECLAMO no nulo (atención de tickets) vs.
             EVENTOS.COD_ASIGNACION_JK3 no nulo (tareas del backlog). Las horas de cada evento se
             calculan como (FECHA_HASTA - FECHA_EVENTO) * 24.

             Si un desarrollador no tiene ningún USUARIOS.COD_DESARROLLADOR asociado, todas las
             semanas devuelven 0 horas en ambas columnas (no es un error).
Última modificación: 2026-11-17 -- alta inicial (change OpenSpec
                     ba-horas-por-semana-dashboard-desarrollador).
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_HORAS_AGENDA_SEM (
    P_COD_DESARROLLADOR INTEGER,
    P_CANT_SEMANAS INTEGER
)
RETURNS (
    SEMANA_INICIO DATE,
    HORAS_ATENCION_TICKETS DECIMAL(18, 3),
    HORAS_TAREAS_BACKLOG DECIMAL(18, 3),
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_COD_USUARIO INTEGER;
DECLARE VARIABLE V_LUNES_ACTUAL DATE;
DECLARE VARIABLE V_OFFSET INTEGER;
DECLARE VARIABLE V_SEMANA_INICIO DATE;
DECLARE VARIABLE V_SEMANA_FIN DATE;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (P_COD_DESARROLLADOR IS NULL OR NOT EXISTS (
        SELECT 1 FROM DESARROLLADORES WHERE COD_DESARROLLADOR = :P_COD_DESARROLLADOR
      )) THEN
  BEGIN
    SEMANA_INICIO = NULL;
    HORAS_ATENCION_TICKETS = 0;
    HORAS_TAREAS_BACKLOG = 0;
    RESULTADO = 0;
    MENSAJE_ERROR = 'Desarrollador no encontrado';
    SUSPEND;
    EXIT;
  END

  IF (P_CANT_SEMANAS IS NULL OR P_CANT_SEMANAS < 1) THEN
    P_CANT_SEMANAS = 8;

  SELECT FIRST 1 U.COD_USUARIO
  FROM USUARIOS U
  WHERE U.COD_DESARROLLADOR = :P_COD_DESARROLLADOR
  INTO :V_COD_USUARIO;

  V_LUNES_ACTUAL = CURRENT_DATE - MOD(EXTRACT(WEEKDAY FROM CURRENT_DATE) + 6, 7);
  V_OFFSET = P_CANT_SEMANAS - 1;

  WHILE (V_OFFSET >= 0) DO
  BEGIN
    V_SEMANA_INICIO = V_LUNES_ACTUAL - V_OFFSET * 7;
    V_SEMANA_FIN = V_SEMANA_INICIO + 6;

    SELECT COALESCE(SUM(CASE WHEN EV.COD_RECLAMO IS NOT NULL
                              THEN CAST((EV.FECHA_HASTA - EV.FECHA_EVENTO) * 24 AS DECIMAL(18, 3))
                              ELSE 0 END), 0),
           COALESCE(SUM(CASE WHEN EV.COD_ASIGNACION_JK3 IS NOT NULL
                              THEN CAST((EV.FECHA_HASTA - EV.FECHA_EVENTO) * 24 AS DECIMAL(18, 3))
                              ELSE 0 END), 0)
    FROM EVENTOS EV
    WHERE EV.COD_USUARIO_CREADOR = :V_COD_USUARIO
      AND EV.FECHA_HASTA IS NOT NULL
      AND CAST(EV.FECHA_EVENTO AS DATE) BETWEEN :V_SEMANA_INICIO AND :V_SEMANA_FIN
    INTO :HORAS_ATENCION_TICKETS, :HORAS_TAREAS_BACKLOG;

    SEMANA_INICIO = V_SEMANA_INICIO;
    SUSPEND;

    V_OFFSET = V_OFFSET - 1;
  END
END^

SET TERM ; ^
