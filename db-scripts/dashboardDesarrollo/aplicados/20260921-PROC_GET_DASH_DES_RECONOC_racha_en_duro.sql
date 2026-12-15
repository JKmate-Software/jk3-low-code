/*
Nombre: PROC_GET_DASH_DES_RECONOC
Descripción: Fix definitivo de la demora de +30s/~1min del bloque "Reconocimiento de la semana"
             (change OpenSpec ba-fix-dashboard-desarrollo-reconocimiento-semana, sección 4). El split
             en NUM/TXT (VARCHAR vs DATE/INTEGER) no resolvió nada -- NUM (sin ninguna columna
             VARCHAR) seguía tardando ~1 minuto, lo que refutó la hipótesis de "mezclar VARCHAR".

             Nueva causa identificada: la sub-query de RACHA_DIAS_SIN_REAPERTURAS es la única de las
             tres (junto a MEJOR_DEV_* y TICKET_VIEJO_*) sin ningún filtro de fecha -- escanea las
             132K filas de DET_RECLAMOS_CLIENTES sin acotar, mientras las otras dos sí están acotadas
             a los últimos 7 días. Además, con el criterio actual de "reapertura" (última fila de
             detalle no finalizada/cerrada, pero una fila anterior del mismo reclamo sí lo estuvo),
             NO HAY NINGÚN TICKET que matchee en toda la historia de la base (confirmado por
             query_database sin límite de fecha) -- el resultado real de esta sub-query SIEMPRE es
             -1 (RACHA_DIAS_SIN_REAPERTURAS = -1, "sin reaperturas registradas"), pese al costo de
             escanear toda la tabla para calcularlo.

             Por eso este fix vuelve a un único procedure (se abandona el split NUM/TXT -- las
             columnas VARCHAR/DATE/INTEGER mezcladas nunca fueron el problema real) y HARDCODEA
             RACHA_DIAS_SIN_REAPERTURAS en -1 en vez de ejecutar la query sin acotar. Si en el futuro
             se define un criterio real de "reapertura" que si tenga datos, hay que:
             1) acotarlo a un rango de fechas razonable (ej. últimos 7/30 días, igual que las otras
                dos sub-queries) para que no vuelva a ser un full-scan, y
             2) confirmar con el desarrollador cuál es el criterio de negocio correcto, porque el
                actual nunca matchea nada (ver design.md, sección de diagnóstico de "reabiertos").

             MEJOR_DEV_*/TICKET_VIEJO_* quedan exactamente igual que el procedure original (mismos
             JOINs, mismo contrato de columnas) -- solo cambia RACHA_DIAS_SIN_REAPERTURAS.
Fecha: 2026-09-21 -- change OpenSpec ba-fix-dashboard-desarrollo-reconocimiento-semana.
*/
CREATE OR ALTER PROCEDURE PROC_GET_DASH_DES_RECONOC (
    P_DUMMY INTEGER
)
RETURNS (
    PERIODO_DESDE DATE,
    PERIODO_HASTA DATE,
    MEJOR_DEV_COD_DESARROLLADOR INTEGER,
    MEJOR_DEV_ALIAS VARCHAR(100),
    MEJOR_DEV_CANT_TAREAS INTEGER,
    TICKET_VIEJO_COD_RECLAMO INTEGER,
    TICKET_VIEJO_TITULO VARCHAR(200),
    TICKET_VIEJO_DIAS_ABIERTO INTEGER,
    TICKET_VIEJO_CANT_TAREAS INTEGER,
    TICKET_VIEJO_DEV_ALIAS VARCHAR(100),
    RACHA_DIAS_SIN_REAPERTURAS INTEGER
)
AS
DECLARE VARIABLE V_DESDE TIMESTAMP;
DECLARE VARIABLE V_DEV_COD INTEGER;
BEGIN
  V_DESDE = DATEADD(-7 DAY TO CURRENT_DATE);
  PERIODO_DESDE = CAST(V_DESDE AS DATE);
  PERIODO_HASTA = CURRENT_DATE;

  SELECT FIRST 1
    T.COD_DESARROLLADOR, COALESCE(DV.ALIAS, DV.NOMBRE, ''), T.CANT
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
  INTO :MEJOR_DEV_COD_DESARROLLADOR, :MEJOR_DEV_ALIAS, :MEJOR_DEV_CANT_TAREAS;

  MEJOR_DEV_COD_DESARROLLADOR = COALESCE(MEJOR_DEV_COD_DESARROLLADOR, -1);
  MEJOR_DEV_ALIAS = COALESCE(MEJOR_DEV_ALIAS, '');
  MEJOR_DEV_CANT_TAREAS = COALESCE(MEJOR_DEV_CANT_TAREAS, 0);

  SELECT FIRST 1
    R.COD_RECLAMO, R.TITULO, CAST(D.FECHA_ORDEN - R.FECHA_HORA AS INTEGER)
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
  INTO :TICKET_VIEJO_COD_RECLAMO, :TICKET_VIEJO_TITULO, :TICKET_VIEJO_DIAS_ABIERTO;

  TICKET_VIEJO_COD_RECLAMO = COALESCE(TICKET_VIEJO_COD_RECLAMO, -1);
  TICKET_VIEJO_TITULO = COALESCE(TICKET_VIEJO_TITULO, '');
  TICKET_VIEJO_DIAS_ABIERTO = COALESCE(TICKET_VIEJO_DIAS_ABIERTO, 0);

  IF (TICKET_VIEJO_COD_RECLAMO <> -1) THEN
  BEGIN
    SELECT COUNT(*) FROM ASIGNACION_JK3 A
    WHERE A.NRO_TICKET = CAST(:TICKET_VIEJO_COD_RECLAMO AS VARCHAR(20))
    INTO :TICKET_VIEJO_CANT_TAREAS;

    V_DEV_COD = NULL;
    SELECT FIRST 1 H.COD_DESARROLLADOR
    FROM ASIGNACION_JK3 A
    JOIN HORARIOS_DESARROLLADORES H ON H.COD_ASIGNACION_JK3 = A.COD_ASIGNACION_JK3
    WHERE A.NRO_TICKET = CAST(:TICKET_VIEJO_COD_RECLAMO AS VARCHAR(20))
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
  BEGIN
    TICKET_VIEJO_CANT_TAREAS = 0;
    TICKET_VIEJO_DEV_ALIAS = '';
  END

  -- Hardcodeado: con el criterio actual de "reapertura" no hay ningún ticket que matchee en toda
  -- la historia (confirmado por SQL directo sin límite de fecha), y la query sin acotar (full-scan
  -- de DET_RECLAMOS_CLIENTES) es la causa confirmada de la demora del bloque. Ver comentario de
  -- cabecera y design.md del change para el detalle y las condiciones para revertir esto.
  RACHA_DIAS_SIN_REAPERTURAS = -1;

  SUSPEND;
END
