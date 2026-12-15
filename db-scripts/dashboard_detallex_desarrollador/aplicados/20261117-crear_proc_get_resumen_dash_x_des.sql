/*
Nombre: PROC_GET_RESUMEN_DASH_X_DES
Descripción: Resumen de estadísticas de un desarrollador puntual para las 5 stat cards de
             abm/dashboardDetallexDesarrollador (change OpenSpec
             ba-stat-cards-dashboard-desarrollador). Recibe P_COD_DESARROLLADOR y devuelve en una
             sola fila: tickets atendidos (esta semana), tareas del backlog cerradas (esta semana),
             tiempo de ciclo (30 días), % de reaperturas (30 días) y horas trabajadas/esperadas
             (esta semana).

             Supuestos a confirmar con el desarrollador antes de ejecutar (no estaban en el
             alcance original, surgieron al revisar el esquema real):
             - El desarrollador logueado se resuelve a un usuario vía USUARIOS.COD_DESARROLLADOR
               (no hay columna inversa en DESARROLLADORES). Si un desarrollador no tiene ningún
               USUARIOS.COD_DESARROLLADOR asociado, TICKETS_ATENDIDOS/TIEMPO_CICLO/
               PCT_REABIERTOS_30D/HORAS_TRABAJADAS quedan en 0 (no es un error, solo no hay
               actividad de ticket/agenda para ese desarrollador).
             - "Tickets atendidos" = tickets distintos con al menos un evento de agenda
               (EVENTOS.COD_RECLAMO no nulo) creado por el usuario del desarrollador esta semana
               (lunes a hoy) -- no es "tickets cerrados".
             - "Tareas del backlog cerradas" sigue el mismo criterio ya aprobado en
               dashboardDesarrollo (ver db-scripts/dashboardDesarrollo/aplicados/
               20260917-PROC_GET_DASH_DES_RESUMEN_tareas_cerradas.sql): HORARIOS_DESARROLLADORES
               con PORCENTAJE_FIN=100, MIN(HORARIO_FIN) por COD_ASIGNACION_JK3 como fecha de
               cierre, acá filtrado por COD_DESARROLLADOR.
             - "Horas trabajadas" suma únicamente EVENTOS de agenda del usuario del desarrollador
               donde COD_RECLAMO o COD_ASIGNACION_JK3 no es nulo (ticket o tarea), esta semana.
               "Horas esperadas" es una constante semanal (40h), mismo patrón que
               META_DIARIA_EQUIPO en PROC_GET_DASH_DES_RESUMEN.
             - "% Reaperturas (30 días)" se calcula sobre los cierres de ESTE desarrollador en los
               últimos 30 días (D.COD_USUARIO_DESTINO = usuario del desarrollador en el paso de
               cierre), marcando como reabierto todo cierre que tuvo actividad posterior en
               DET_RECLAMOS_CLIENTES -- adaptación por desarrollador del criterio ya usado en
               dashboardDesarrollo/PROC_GET_DASH_DES_CALIDAD (ahí es global, sin filtrar por quien
               cerró).
             - "Tiempo de ciclo" es el promedio de días entre creación (RECLAMOS.FECHA_HORA) y
               cierre (DET_RECLAMOS_CLIENTES.FECHA_ORDEN) de los tickets cerrados por este
               desarrollador en los últimos 30 días -- mismo cálculo que
               PROC_GET_DASH_DES_TIEMPO_RES, filtrado por COD_USUARIO_DESTINO.
Última modificación: 2026-11-17 -- alta inicial (change OpenSpec ba-stat-cards-dashboard-desarrollador).
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_RESUMEN_DASH_X_DES (
    P_COD_DESARROLLADOR INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    TICKETS_ATENDIDOS INTEGER,
    TAREAS_BACKLOG_CERRADAS INTEGER,
    TIEMPO_CICLO NUMERIC(18, 3),
    PCT_REABIERTOS_30D NUMERIC(5, 2),
    HORAS_TRABAJADAS NUMERIC(18, 3),
    HORAS_ESPERADAS NUMERIC(18, 3)
)
AS
DECLARE VARIABLE V_COD_USUARIO INTEGER;
DECLARE VARIABLE V_INICIO_SEMANA DATE;
DECLARE VARIABLE V_RESUELTOS_30D INTEGER;
DECLARE VARIABLE V_REABIERTOS_30D INTEGER;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;
  TICKETS_ATENDIDOS = 0;
  TAREAS_BACKLOG_CERRADAS = 0;
  TIEMPO_CICLO = 0;
  PCT_REABIERTOS_30D = 0;
  HORAS_TRABAJADAS = 0;
  HORAS_ESPERADAS = 40;

  IF (P_COD_DESARROLLADOR IS NULL OR NOT EXISTS (
        SELECT 1 FROM DESARROLLADORES WHERE COD_DESARROLLADOR = :P_COD_DESARROLLADOR
      )) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Desarrollador no encontrado';
    SUSPEND;
    EXIT;
  END

  V_INICIO_SEMANA = CURRENT_DATE - MOD(EXTRACT(WEEKDAY FROM CURRENT_DATE) + 6, 7);

  SELECT FIRST 1 U.COD_USUARIO
  FROM USUARIOS U
  WHERE U.COD_DESARROLLADOR = :P_COD_DESARROLLADOR
  INTO :V_COD_USUARIO;

  -- Tickets atendidos esta semana: tickets distintos con agenda (evento) del usuario, no cierres.
  SELECT COUNT(DISTINCT EV.COD_RECLAMO)
  FROM EVENTOS EV
  WHERE EV.COD_USUARIO_CREADOR = :V_COD_USUARIO
    AND EV.COD_RECLAMO IS NOT NULL
    AND CAST(EV.FECHA_EVENTO AS DATE) >= :V_INICIO_SEMANA
  INTO :TICKETS_ATENDIDOS;

  -- Tareas del backlog cerradas esta semana (mismo criterio ya aprobado en dashboardDesarrollo).
  SELECT COUNT(*) FROM (
    SELECT H.COD_ASIGNACION_JK3, MIN(H.HORARIO_FIN) AS FECHA_CIERRE
    FROM HORARIOS_DESARROLLADORES H
    WHERE H.COD_DESARROLLADOR = :P_COD_DESARROLLADOR
      AND H.PORCENTAJE_FIN = 100
    GROUP BY H.COD_ASIGNACION_JK3
  ) T
  WHERE CAST(T.FECHA_CIERRE AS DATE) >= :V_INICIO_SEMANA
  INTO :TAREAS_BACKLOG_CERRADAS;

  -- Tiempo de ciclo (30 días) de los tickets cerrados por este desarrollador.
  SELECT AVG(CAST(D.FECHA_ORDEN - R.FECHA_HORA AS DECIMAL(18, 3)))
  FROM RECLAMOS R
  JOIN DET_RECLAMOS_CLIENTES D ON D.COD_RECLAMO = R.COD_RECLAMO
  JOIN RESULTADOS_RECLAMOS RR ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  JOIN ESTADOS_RECLAMOS ER ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
  WHERE (COALESCE(ER.FINALIZADO, 0) = 1 OR COALESCE(RR.CERRADO, 0) = 1)
    AND D.COD_USUARIO_DESTINO = :V_COD_USUARIO
    AND D.FECHA_ORDEN >= DATEADD(-30 DAY TO CURRENT_DATE)
    AND NOT EXISTS (
      SELECT 1 FROM DET_RECLAMOS_CLIENTES D2
      WHERE D2.COD_RECLAMO = D.COD_RECLAMO
        AND (D2.FECHA_ORDEN > D.FECHA_ORDEN
          OR (D2.FECHA_ORDEN = D.FECHA_ORDEN AND D2.COD_MENSAJE_CLIENTE > D.COD_MENSAJE_CLIENTE))
      PLAN (D2 INDEX (PK_DET_RECLAMOS_CLIENTES))
    )
  INTO :TIEMPO_CICLO;
  IF (TIEMPO_CICLO IS NULL) THEN TIEMPO_CICLO = 0;

  -- % Reaperturas (30 días): cierres de este desarrollador que tuvieron actividad posterior.
  SELECT COUNT(*)
  FROM RECLAMOS R
  JOIN DET_RECLAMOS_CLIENTES D ON D.COD_RECLAMO = R.COD_RECLAMO
  JOIN RESULTADOS_RECLAMOS RR ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  JOIN ESTADOS_RECLAMOS ER ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
  WHERE (COALESCE(ER.FINALIZADO, 0) = 1 OR COALESCE(RR.CERRADO, 0) = 1)
    AND D.COD_USUARIO_DESTINO = :V_COD_USUARIO
    AND D.FECHA_ORDEN >= DATEADD(-30 DAY TO CURRENT_DATE)
  INTO :V_RESUELTOS_30D;

  SELECT COUNT(*)
  FROM RECLAMOS R
  JOIN DET_RECLAMOS_CLIENTES D ON D.COD_RECLAMO = R.COD_RECLAMO
  JOIN RESULTADOS_RECLAMOS RR ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  JOIN ESTADOS_RECLAMOS ER ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
  WHERE (COALESCE(ER.FINALIZADO, 0) = 1 OR COALESCE(RR.CERRADO, 0) = 1)
    AND D.COD_USUARIO_DESTINO = :V_COD_USUARIO
    AND D.FECHA_ORDEN >= DATEADD(-30 DAY TO CURRENT_DATE)
    AND EXISTS (
      SELECT 1 FROM DET_RECLAMOS_CLIENTES D3
      WHERE D3.COD_RECLAMO = D.COD_RECLAMO
        AND (D3.FECHA_ORDEN > D.FECHA_ORDEN
          OR (D3.FECHA_ORDEN = D.FECHA_ORDEN AND D3.COD_MENSAJE_CLIENTE > D.COD_MENSAJE_CLIENTE))
    )
  INTO :V_REABIERTOS_30D;

  IF (COALESCE(V_RESUELTOS_30D, 0) > 0) THEN
    PCT_REABIERTOS_30D = CAST(100.0 * V_REABIERTOS_30D / V_RESUELTOS_30D AS NUMERIC(5, 2));

  -- Horas trabajadas esta semana: agenda del usuario con ticket o tarea asociada.
  SELECT COALESCE(SUM(CAST((EV.FECHA_HASTA - EV.FECHA_EVENTO) * 24 AS DECIMAL(18, 3))), 0)
  FROM EVENTOS EV
  WHERE EV.COD_USUARIO_CREADOR = :V_COD_USUARIO
    AND EV.FECHA_HASTA IS NOT NULL
    AND (EV.COD_RECLAMO IS NOT NULL OR EV.COD_ASIGNACION_JK3 IS NOT NULL)
    AND CAST(EV.FECHA_EVENTO AS DATE) >= :V_INICIO_SEMANA
  INTO :HORAS_TRABAJADAS;

  SUSPEND;
END^

SET TERM ; ^
