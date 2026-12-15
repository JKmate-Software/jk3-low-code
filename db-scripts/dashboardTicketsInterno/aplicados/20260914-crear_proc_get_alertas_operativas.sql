/*
Nombre: PROC_GET_ALERTAS_OPERATIVAS
Descripción: Alertas operativas reales para el dashboard interno de tickets
             (abm/dashboardTicketsInterno), reemplazando el mock hardcodeado `alertasOperativasMock`.
             Devuelve una única fila con 3 contadores (mismo patrón de agrupamiento en un solo SP/una
             sola llamada que ya usa PROC_GET_DASH_TICKETS_INICIO, para evitar 3 round-trips):

             - COMENTARIOS_SIN_RESPONDER: tickets abiertos (no finalizados, no cancelados) cuyo
               último mensaje (DET_RECLAMOS_CLIENTES más reciente por COD_RECLAMO, mismo patrón
               "último mensaje" que PROC_GET_PEND_X_RESP/PROC_GET_DASH_TICKETS_INICIO) fue escrito
               por un usuario del lado cliente -- se determina igual que ES_MENSAJE_CLIENTE en
               PROC_GET_HITOS_TICKET_PORTAL: EXISTS en CLIENTES_USUARIOS para
               (MENSAJES_CLIENTES.COD_CLIENTE, MENSAJES_CLIENTES.COD_USUARIO).
             - TAREAS_PENDIENTES_CIERRE: COUNT(*) de ASIGNACION_JK3 con ESTADO_ASIGNACION <>
               'FINALIZADA', a nivel de todo el equipo (sin filtrar por desarrollador).
             - TICKETS_RESUELTOS_HOY: tickets cuyo último estado (mismo patrón "último
               DET_RECLAMOS_CLIENTES") resuelve a FINALIZADO=1 (o RESULTADOS_RECLAMOS.CERRADO=1) y
               cuyo FECHA_ORDEN cae en el día de hoy -- mismo criterio exacto que
               PROC_GET_DASH_DES_RESUMEN (db-scripts/dashboardDesarrollo/aplicados/
               20260914-PROC_GET_DASH_DES_RESUMEN.sql), creado el mismo día para el concepto análogo
               "tickets cerrados hoy" en dashboardDesarrollo. No excluye cancelados, consistente con
               ese precedente. NOTA: se descartó la noción inicial de "pendiente de confirmación del
               cliente" -- verificado contra el esquema real (RECLAMOS/RESULTADOS_RECLAMOS/
               ESTADOS_RECLAMOS/DET_RECLAMOS_CLIENTES/MENSAJES_CLIENTES) que no existe tal columna;
               confirmado con el desarrollador usar simplemente FINALIZADO (ver design.md, change
               ba-dashboard-interno-alertas-novedades, Decisión 1).
Última modificación: 2026-09-14 -- creación (change OpenSpec ba-dashboard-interno-alertas-novedades).
*/
CREATE OR ALTER PROCEDURE PROC_GET_ALERTAS_OPERATIVAS
RETURNS (
    COMENTARIOS_SIN_RESPONDER INTEGER,
    TAREAS_PENDIENTES_CIERRE INTEGER,
    TICKETS_RESUELTOS_HOY INTEGER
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
  JOIN MENSAJES_CLIENTES M
    ON M.COD_MENSAJE_CLIENTE = D.COD_MENSAJE_CLIENTE
  WHERE COALESCE(ER.FINALIZADO, 0) = 0
    AND ER.ESTADO <> 'CANCELADO'
    AND EXISTS (
      SELECT 1
      FROM CLIENTES_USUARIOS CU
      WHERE CU.COD_CLIENTE = M.COD_CLIENTE
        AND CU.COD_USUARIO = M.COD_USUARIO
    )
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
  INTO :COMENTARIOS_SIN_RESPONDER;

  SELECT COUNT(*)
  FROM ASIGNACION_JK3
  WHERE ESTADO_ASIGNACION <> 'FINALIZADA'
  INTO :TAREAS_PENDIENTES_CIERRE;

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
  INTO :TICKETS_RESUELTOS_HOY;

  SUSPEND;
END
