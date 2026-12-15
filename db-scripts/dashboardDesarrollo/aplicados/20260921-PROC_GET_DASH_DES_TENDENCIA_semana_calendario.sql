/*
Nombre: PROC_GET_DASH_DES_TENDENCIA
Descripción: Cambia el período evaluado por el panel "Cerrados vs. Creados" (PANEL_TENDENCIA_7D) de
             una ventana móvil de los últimos 7 días (V_OFFSET -6..0 respecto a CURRENT_DATE) a la
             semana calendario actual (lunes a domingo de la semana en la que cae CURRENT_DATE).
             El loop ahora recorre V_OFFSET 0..6 relativo al lunes de esa semana, devolviendo siempre
             7 filas -- incluidos los días futuros (si CURRENT_DATE no es domingo), con los 3
             contadores en 0 para esos días. Los 3 SELECT COUNT(*) internos no cambian.
Última modificación: 2026-09-21 -- cambia ventana móvil por semana calendario actual (change OpenSpec
             ba-fix-ventana-semana-reconocimiento-dashboard-desarrollo).
*/
CREATE OR ALTER PROCEDURE PROC_GET_DASH_DES_TENDENCIA (
    P_DUMMY INTEGER
)
RETURNS (
    FECHA DATE,
    CANTIDAD_CERRADOS INTEGER,
    CANTIDAD_CREADOS INTEGER,
    CANTIDAD_TAREAS_SIN_TICKET INTEGER
)
AS
DECLARE VARIABLE V_LUNES DATE;
DECLARE VARIABLE V_OFFSET INTEGER;
DECLARE VARIABLE V_FECHA DATE;
BEGIN
  V_LUNES = CURRENT_DATE - MOD(EXTRACT(WEEKDAY FROM CURRENT_DATE) + 6, 7);
  V_OFFSET = 0;
  WHILE (V_OFFSET <= 6) DO
  BEGIN
    V_FECHA = CAST(DATEADD(:V_OFFSET DAY TO :V_LUNES) AS DATE);

    SELECT COUNT(*)
    FROM RECLAMOS R
    JOIN DET_RECLAMOS_CLIENTES D ON D.COD_RECLAMO = R.COD_RECLAMO
    JOIN RESULTADOS_RECLAMOS RR ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
    JOIN ESTADOS_RECLAMOS ER ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
    WHERE (COALESCE(ER.FINALIZADO, 0) = 1 OR COALESCE(RR.CERRADO, 0) = 1)
      AND CAST(D.FECHA_ORDEN AS DATE) = :V_FECHA
      AND NOT EXISTS (
        SELECT 1 FROM DET_RECLAMOS_CLIENTES D2
        WHERE D2.COD_RECLAMO = D.COD_RECLAMO
          AND (D2.FECHA_ORDEN > D.FECHA_ORDEN
            OR (D2.FECHA_ORDEN = D.FECHA_ORDEN AND D2.COD_MENSAJE_CLIENTE > D.COD_MENSAJE_CLIENTE))
        PLAN (D2 INDEX (PK_DET_RECLAMOS_CLIENTES))
      )
    INTO :CANTIDAD_CERRADOS;

    SELECT COUNT(*) FROM RECLAMOS R WHERE CAST(R.FECHA_HORA AS DATE) = :V_FECHA
    INTO :CANTIDAD_CREADOS;

    SELECT COUNT(*)
    FROM ASIGNACION_JK3 A
    WHERE A.NRO_TICKET IS NULL
      AND A.ES_DESCANSO = 0
      AND CAST(A.FECHA_HORA_CREA AS DATE) = :V_FECHA
    INTO :CANTIDAD_TAREAS_SIN_TICKET;

    FECHA = V_FECHA;
    SUSPEND;

    V_OFFSET = V_OFFSET + 1;
  END
END
