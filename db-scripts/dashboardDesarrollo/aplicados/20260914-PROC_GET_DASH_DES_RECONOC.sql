/*
Nombre: PROC_GET_DASH_DES_RECONOC
Descripción: Datos para el banner "Reconocimiento de la semana" del dashboard de desarrollo
             (abm/dashboardDesarrollo), sobre los últimos 7 días:
             - Mejor desarrollador: el usuario destino (DET_RECLAMOS_CLIENTES.COD_USUARIO_DESTINO)
               con más tickets cerrados en el período (mismo criterio de "último estado" que ya
               usan PROC_GET_DASH_TICKETS_ADMIN/PROC_GET_DASH_TICKETS_INICIO).
             - Ticket más antiguo destrabado: entre los tickets cerrados en el período, el de
               fecha de creación (RECLAMOS.FECHA_HORA) más antigua. La cantidad de tareas del
               ticket se cuenta contra ASIGNACION_JK3.NRO_TICKET (que guarda el número de ticket
               en texto plano, confirmado contra datos reales), sin depender de fecha de cierre.
             - Racha sin reaperturas: días transcurridos desde la última vez que un ticket
               cerrado volvió a abrirse (aparece una fila de DET_RECLAMOS_CLIENTES posterior a un
               estado FINALIZADO/CERRADO cuyo nuevo estado no lo es), hasta hoy.
             NOTA: la mención a "N tareas cerradas" del mejor desarrollador que trae el mockup de
             abm/pruebaAdjuntos ("19 tareas y 7 tickets cerrados") NO se incluye acá -- igual que en
             PROC_GET_DASH_DES_RESUMEN, ASIGNACION_JK3 no tiene columna de fecha de cierre y no hay
             forma de acotar tareas cerradas a un período. Queda derivado a una tarea de desarrollo
             aparte.
Última modificación: 2026-09-14 -- creación (change OpenSpec ba-dashboard-desarrollo-estadisticas-equipo).
*/
CREATE OR ALTER PROCEDURE PROC_GET_DASH_DES_RECONOC
RETURNS (
    PERIODO_DESDE DATE,
    PERIODO_HASTA DATE,
    MEJOR_DEV_COD_USUARIO INTEGER,
    MEJOR_DEV_NOMBRE VARCHAR(50),
    MEJOR_DEV_CANT_TICKETS INTEGER,
    TICKET_VIEJO_COD_RECLAMO INTEGER,
    TICKET_VIEJO_TITULO VARCHAR(200),
    TICKET_VIEJO_DIAS_ABIERTO INTEGER,
    TICKET_VIEJO_CANT_TAREAS INTEGER,
    RACHA_DIAS_SIN_REAPERTURAS INTEGER
)
AS
DECLARE VARIABLE V_DESDE TIMESTAMP;
DECLARE VARIABLE V_ULTIMA_REAPERTURA DATE;
BEGIN
  V_DESDE = DATEADD(-7 DAY TO CURRENT_DATE);
  PERIODO_DESDE = CAST(V_DESDE AS DATE);
  PERIODO_HASTA = CURRENT_DATE;

  -- Mejor desarrollador: más tickets cerrados en el período
  SELECT FIRST 1
    D.COD_USUARIO_DESTINO,
    U.NOMBRE,
    COUNT(*)
  FROM RECLAMOS R
  JOIN DET_RECLAMOS_CLIENTES D
    ON D.COD_RECLAMO = R.COD_RECLAMO
  JOIN RESULTADOS_RECLAMOS RR
    ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  JOIN ESTADOS_RECLAMOS ER
    ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
  LEFT JOIN USUARIOS U
    ON U.COD_USUARIO = D.COD_USUARIO_DESTINO
  WHERE (COALESCE(ER.FINALIZADO, 0) = 1 OR COALESCE(RR.CERRADO, 0) = 1)
    AND D.FECHA_ORDEN >= :V_DESDE
    AND D.COD_USUARIO_DESTINO IS NOT NULL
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
  GROUP BY D.COD_USUARIO_DESTINO, U.NOMBRE
  ORDER BY COUNT(*) DESC
  INTO :MEJOR_DEV_COD_USUARIO, :MEJOR_DEV_NOMBRE, :MEJOR_DEV_CANT_TICKETS;

  -- Ticket más antiguo destrabado: entre los cerrados en el período, el de creación más antigua
  SELECT FIRST 1
    R.COD_RECLAMO,
    R.TITULO,
    CAST(D.FECHA_ORDEN - R.FECHA_HORA AS INTEGER)
  FROM RECLAMOS R
  JOIN DET_RECLAMOS_CLIENTES D
    ON D.COD_RECLAMO = R.COD_RECLAMO
  JOIN RESULTADOS_RECLAMOS RR
    ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  JOIN ESTADOS_RECLAMOS ER
    ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
  WHERE (COALESCE(ER.FINALIZADO, 0) = 1 OR COALESCE(RR.CERRADO, 0) = 1)
    AND D.FECHA_ORDEN >= :V_DESDE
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
  ORDER BY R.FECHA_HORA ASC
  INTO :TICKET_VIEJO_COD_RECLAMO, :TICKET_VIEJO_TITULO, :TICKET_VIEJO_DIAS_ABIERTO;

  IF (TICKET_VIEJO_COD_RECLAMO IS NOT NULL) THEN
    SELECT COUNT(*)
    FROM ASIGNACION_JK3 A
    WHERE A.NRO_TICKET = CAST(:TICKET_VIEJO_COD_RECLAMO AS VARCHAR(20))
    INTO :TICKET_VIEJO_CANT_TAREAS;
  ELSE
    TICKET_VIEJO_CANT_TAREAS = 0;

  -- Racha sin reaperturas: días desde la última reapertura detectada (o desde el ticket cerrado
  -- más antiguo si nunca se detectó una) hasta hoy.
  SELECT MAX(CAST(D.FECHA_ORDEN AS DATE))
  FROM DET_RECLAMOS_CLIENTES D
  JOIN RESULTADOS_RECLAMOS RR
    ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  JOIN ESTADOS_RECLAMOS ER
    ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
  WHERE COALESCE(ER.FINALIZADO, 0) = 0
    AND COALESCE(RR.CERRADO, 0) = 0
    AND EXISTS (
      SELECT 1
      FROM DET_RECLAMOS_CLIENTES D_PREV
      JOIN RESULTADOS_RECLAMOS RR_PREV
        ON RR_PREV.COD_RESULTADO_RECLAMO = D_PREV.COD_RESULTADO_RECLAMO
      JOIN ESTADOS_RECLAMOS ER_PREV
        ON ER_PREV.COD_ESTADO_RECLAMO = RR_PREV.COD_ESTADO_RECLAMO
      WHERE D_PREV.COD_RECLAMO = D.COD_RECLAMO
        AND (COALESCE(ER_PREV.FINALIZADO, 0) = 1 OR COALESCE(RR_PREV.CERRADO, 0) = 1)
        AND (
             D_PREV.FECHA_ORDEN < D.FECHA_ORDEN
          OR (D_PREV.FECHA_ORDEN = D.FECHA_ORDEN AND D_PREV.COD_MENSAJE_CLIENTE < D.COD_MENSAJE_CLIENTE)
            )
    )
  INTO :V_ULTIMA_REAPERTURA;

  IF (V_ULTIMA_REAPERTURA IS NULL) THEN
    RACHA_DIAS_SIN_REAPERTURAS = NULL;
  ELSE
    RACHA_DIAS_SIN_REAPERTURAS = CAST(CURRENT_DATE - V_ULTIMA_REAPERTURA AS INTEGER);

  SUSPEND;
END
