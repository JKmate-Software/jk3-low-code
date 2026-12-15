/*
Nombre: PROC_GET_DASH_DES_RESUMEN
Descripción: Resumen del día para las 3 tarjetas superiores del dashboard de desarrollo
             (abm/dashboardDesarrollo): tickets cerrados hoy, tickets creados hoy, cada uno con
             su comparativo contra ayer. Un ticket se considera "cerrado" en la fecha de su
             último cambio de estado (DET_RECLAMOS_CLIENTES más reciente) cuando ese estado
             resulta FINALIZADO o CERRADO -- mismo criterio que ya usan PROC_GET_DASH_TICKETS_ADMIN/
             PROC_GET_DASH_TICKETS_INICIO.
             NOTA: la tarjeta "Tareas Cerradas Hoy" del mockup (abm/pruebaAdjuntos) NO se incluye
             en este procedure -- ASIGNACION_JK3 no tiene ninguna columna de fecha de cierre (se
             confirmó contra el esquema real y contra el mecanismo genérico de auditoría
             AUDITORIA/AUDITORIA_CAMPOS, que tampoco está enlazado a esta tabla), por lo que no hay
             forma de determinar qué tareas se cerraron "hoy". Queda derivado a una tarea de
             desarrollo aparte, a la espera de que se defina/agregue esa columna.
Última modificación: 2026-09-14 -- creación (change OpenSpec ba-dashboard-desarrollo-estadisticas-equipo).
*/
CREATE OR ALTER PROCEDURE PROC_GET_DASH_DES_RESUMEN
RETURNS (
    TICKETS_CERRADOS_HOY INTEGER,
    TICKETS_CERRADOS_AYER INTEGER,
    TICKETS_CREADOS_HOY INTEGER,
    TICKETS_CREADOS_AYER INTEGER
)
AS
BEGIN
  SELECT COUNT(*)
  FROM RECLAMOS R
  JOIN DET_RECLAMOS_CLIENTES D
    ON D.COD_RECLAMO = R.COD_RECLAMO
  JOIN RESULTADOS_RECLAMOS RR
    ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  JOIN ESTADOS_RECLAMOS ER
    ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
  WHERE (COALESCE(ER.FINALIZADO, 0) = 1 OR COALESCE(RR.CERRADO, 0) = 1)
    AND CAST(D.FECHA_ORDEN AS DATE) = CURRENT_DATE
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
  INTO :TICKETS_CERRADOS_HOY;

  SELECT COUNT(*)
  FROM RECLAMOS R
  JOIN DET_RECLAMOS_CLIENTES D
    ON D.COD_RECLAMO = R.COD_RECLAMO
  JOIN RESULTADOS_RECLAMOS RR
    ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  JOIN ESTADOS_RECLAMOS ER
    ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
  WHERE (COALESCE(ER.FINALIZADO, 0) = 1 OR COALESCE(RR.CERRADO, 0) = 1)
    AND CAST(D.FECHA_ORDEN AS DATE) = CAST(DATEADD(-1 DAY TO CURRENT_DATE) AS DATE)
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
  INTO :TICKETS_CERRADOS_AYER;

  SELECT COUNT(*)
  FROM RECLAMOS R
  WHERE CAST(R.FECHA_HORA AS DATE) = CURRENT_DATE
  INTO :TICKETS_CREADOS_HOY;

  SELECT COUNT(*)
  FROM RECLAMOS R
  WHERE CAST(R.FECHA_HORA AS DATE) = CAST(DATEADD(-1 DAY TO CURRENT_DATE) AS DATE)
  INTO :TICKETS_CREADOS_AYER;

  SUSPEND;
END
