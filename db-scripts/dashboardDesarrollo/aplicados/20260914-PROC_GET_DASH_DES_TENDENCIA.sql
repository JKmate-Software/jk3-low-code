/*
Nombre: PROC_GET_DASH_DES_TENDENCIA
Descripción: Serie diaria (últimos 7 días, incluyendo hoy) de tickets cerrados vs. tickets
             creados, para el panel "Cerrados vs. creados - últimos 7 días" del dashboard de
             desarrollo (abm/dashboardDesarrollo). Un ticket se considera "cerrado" en la fecha
             de su último cambio de estado (DET_RECLAMOS_CLIENTES más reciente) cuando ese estado
             resulta FINALIZADO o CERRADO -- mismo criterio que ya usan PROC_GET_DASH_TICKETS_ADMIN/
             PROC_GET_DASH_TICKETS_INICIO. Devuelve un registro por día (7 filas), de más antiguo a
             más reciente.
Última modificación: 2026-09-11 -- creación (change OpenSpec ba-dashboard-desarrollo-estadisticas-equipo).
*/
CREATE OR ALTER PROCEDURE PROC_GET_DASH_DES_TENDENCIA
RETURNS (
    FECHA DATE,
    CANTIDAD_CERRADOS INTEGER,
    CANTIDAD_CREADOS INTEGER
)
AS
DECLARE VARIABLE V_OFFSET INTEGER;
DECLARE VARIABLE V_FECHA DATE;
BEGIN
  V_OFFSET = -6;
  WHILE (V_OFFSET <= 0) DO
  BEGIN
    V_FECHA = CAST(DATEADD(:V_OFFSET DAY TO CURRENT_DATE) AS DATE);

    SELECT COUNT(*)
    FROM RECLAMOS R
    JOIN DET_RECLAMOS_CLIENTES D
      ON D.COD_RECLAMO = R.COD_RECLAMO
    JOIN RESULTADOS_RECLAMOS RR
      ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
    JOIN ESTADOS_RECLAMOS ER
      ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
    WHERE (COALESCE(ER.FINALIZADO, 0) = 1 OR COALESCE(RR.CERRADO, 0) = 1)
      AND CAST(D.FECHA_ORDEN AS DATE) = :V_FECHA
      AND NOT EXISTS (
        SELECT 1
        FROM DET_RECLAMOS_CLIENTES D2
        WHERE D2.COD_RECLAMO = D.COD_RECLAMO
          AND (
               D2.FECHA_ORDEN > D.FECHA_ORDEN
            OR (D2.FECHA_ORDEN = D.FECHA_ORDEN AND D2.COD_MENSAJE_CLIENTE > D.COD_MENSAJE_CLIENTE)
              )
        PLAN (D2 INDEX (PK_DET_RECLAMOS_CLIENTES))
      )
    INTO :CANTIDAD_CERRADOS;

    SELECT COUNT(*)
    FROM RECLAMOS R
    WHERE CAST(R.FECHA_HORA AS DATE) = :V_FECHA
    INTO :CANTIDAD_CREADOS;

    FECHA = V_FECHA;
    SUSPEND;

    V_OFFSET = V_OFFSET + 1;
  END
END
