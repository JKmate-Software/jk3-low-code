/*
Nombre: PROC_TEST_RECONOC_SOLO_VARCHAR
Descripción: Procedure de DIAGNÓSTICO TEMPORAL para el change OpenSpec
             ba-fix-dashboard-desarrollo-reconocimiento-semana (task 3.3) -- NO es un fix a aplicar
             en el formulario real. Aísla la hipótesis "la mezcla de tipos VARCHAR + DATE + INTEGER
             en el mismo DATASET_PROCEDURE es la causa de la demora de +30s de
             PROC_GET_DASH_DES_RECONOC" (confirmada por el desarrollador el 2026-09-18 como la más
             fuerte, ver design.md). Reproduce exactamente los mismos JOINs/lógica de negocio que
             PROC_GET_DASH_DES_RECONOC (mismo origen: 20260918-PROC_GET_DASH_DES_RECONOC_mejor_dev_por_tareas.sql)
             pero SOLO devuelve las 3 columnas VARCHAR (alias/título), sin ninguna columna DATE ni
             INTEGER -- si el webservice envuelto sobre este procedure carga rápido (comparable al
             resto del dashboard) mientras que PROC_GET_DASH_DES_RECONOC sigue tardando +30s, confirma
             la hipótesis. Si sigue tardando igual, la descarta (la causa sería otra: volumen de JOINs,
             tamaño del dataset, etc., no la mezcla de tipos).

Uso previsto (no ejecutar sin confirmación explícita del desarrollador):
  1. Aplicar este script (CREATE PROCEDURE, nuevo objeto, no toca PROC_GET_DASH_DES_RECONOC).
  2. Envolverlo con `crear_webservice_desde_procedure` (webservice de prueba, SIN linkear a
     abm/dashboardDesarrollo ni a ningún otro formulario).
  3. Medir su tiempo de respuesta vía WebserviceJKMT.Ejecutar (Playwright/Claude in Chrome) y
     compararlo contra PROC_GET_DASH_DES_RECONOC y contra los otros 5 webservices del dashboard.
  4. Documentar el resultado en design.md.
  5. Dar de baja este procedure de prueba (no queda como parte del sistema real) una vez concluido
     el diagnóstico -- ver db-scripts/README.md para el criterio de limpieza de objetos de prueba.
Fecha: 2026-09-18 -- change OpenSpec ba-fix-dashboard-desarrollo-reconocimiento-semana.
*/
CREATE OR ALTER PROCEDURE PROC_TEST_RECONOC_SOLO_VARCHAR (
    P_DUMMY INTEGER
)
RETURNS (
    MEJOR_DEV_ALIAS VARCHAR(100),
    TICKET_VIEJO_TITULO VARCHAR(200),
    TICKET_VIEJO_DEV_ALIAS VARCHAR(100)
)
AS
DECLARE VARIABLE V_DESDE TIMESTAMP;
DECLARE VARIABLE V_DEV_COD INTEGER;
DECLARE VARIABLE V_TICKET_VIEJO_COD_RECLAMO INTEGER;
BEGIN
  V_DESDE = DATEADD(-7 DAY TO CURRENT_DATE);

  SELECT FIRST 1
    COALESCE(DV.ALIAS, DV.NOMBRE, '')
  FROM (
    SELECT H.COD_DESARROLLADOR, COUNT(*) AS CANT
    FROM HORARIOS_DESARROLLADORES H
    WHERE H.PORCENTAJE_FIN = 100
      AND H.HORARIO_FIN >= :V_DESDE
      AND NOT EXISTS (
        SELECT 1 FROM HORARIOS_DESARROLLADORES H2
        WHERE H2.COD_ASIGNACION_JK3 = H.COD_ASIGNACION_JK3
          AND H2.PORCENTAJE_FIN = 100
          AND H2.HORARIO_FIN < H.HORARIO_FIN
      )
    GROUP BY H.COD_DESARROLLADOR
  ) T
  LEFT JOIN DESARROLLADORES DV ON DV.COD_DESARROLLADOR = T.COD_DESARROLLADOR
  ORDER BY T.CANT DESC
  INTO :MEJOR_DEV_ALIAS;

  MEJOR_DEV_ALIAS = COALESCE(MEJOR_DEV_ALIAS, '');

  V_TICKET_VIEJO_COD_RECLAMO = NULL;
  SELECT FIRST 1
    R.COD_RECLAMO, R.TITULO
  FROM RECLAMOS R
  JOIN DET_RECLAMOS_CLIENTES D ON D.COD_RECLAMO = R.COD_RECLAMO
  JOIN RESULTADOS_RECLAMOS RR ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  JOIN ESTADOS_RECLAMOS ER ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
  WHERE (COALESCE(ER.FINALIZADO, 0) = 1 OR COALESCE(RR.CERRADO, 0) = 1)
    AND D.FECHA_ORDEN >= :V_DESDE
    AND NOT EXISTS (
      SELECT 1 FROM DET_RECLAMOS_CLIENTES D2
      WHERE D2.COD_RECLAMO = D.COD_RECLAMO
        AND (D2.FECHA_ORDEN > D.FECHA_ORDEN
          OR (D2.FECHA_ORDEN = D.FECHA_ORDEN AND D2.COD_MENSAJE_CLIENTE > D.COD_MENSAJE_CLIENTE))
      PLAN (D2 INDEX (PK_DET_RECLAMOS_CLIENTES))
    )
  ORDER BY R.FECHA_HORA ASC
  INTO :V_TICKET_VIEJO_COD_RECLAMO, :TICKET_VIEJO_TITULO;

  TICKET_VIEJO_TITULO = COALESCE(TICKET_VIEJO_TITULO, '');

  IF (V_TICKET_VIEJO_COD_RECLAMO IS NOT NULL) THEN
  BEGIN
    V_DEV_COD = NULL;
    SELECT FIRST 1 H.COD_DESARROLLADOR
    FROM ASIGNACION_JK3 A
    JOIN HORARIOS_DESARROLLADORES H ON H.COD_ASIGNACION_JK3 = A.COD_ASIGNACION_JK3
    WHERE A.NRO_TICKET = CAST(:V_TICKET_VIEJO_COD_RECLAMO AS VARCHAR(20))
      AND H.PORCENTAJE_FIN = 100
    ORDER BY H.HORARIO_FIN DESC
    INTO :V_DEV_COD;

    IF (V_DEV_COD IS NULL) THEN
      TICKET_VIEJO_DEV_ALIAS = '';
    ELSE
      SELECT COALESCE(DV.ALIAS, DV.NOMBRE, '') FROM DESARROLLADORES DV
      WHERE DV.COD_DESARROLLADOR = :V_DEV_COD
      INTO :TICKET_VIEJO_DEV_ALIAS;
  END
  ELSE
    TICKET_VIEJO_DEV_ALIAS = '';

  SUSPEND;
END
