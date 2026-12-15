-- Tarea JKmate #6664 -- Dashboard de documentacion de procesos (abm/dashboardDocumentacionProcesos)
-- Change OpenSpec: ba-dashboard-documentacion-procesos
--
-- Alimenta la UNICA grilla con datos reales del change (vista "Prioridad por tickets"). Todo lo
-- demas del formulario (stat cards, paneles, vista "Consultar documentacion") queda mock en el JS.
--
-- Nombre del procedure (DASHD = Dashboard Documentacion): a pedido explicito del desarrollador,
-- convencion propia de este formulario para nombrar los procedures/webservices que lo alimenten
-- (PROC_GET_<algo>_DASHD), en vez de PROC_LIST_ (ver firebird-conventions -- excepcion puntual
-- acordada con el desarrollador para esta familia de objetos).
--
-- Fuentes de datos reales usadas (confirmadas via extract_ddl/search_objects durante el apply):
--   - RECLAMOS.COD_PROCESO_SISTEMA: liga cada ticket a su proceso (PROCESOS_SISTEMAS).
--   - ARTICULOS_HELPDESK (+ ARTICULOS_HELPDESK_VERSIONES): guia usuario (AUDIENCIA IN (0,2)),
--     guia tecnica (AUDIENCIA IN (1,2)) y video (URL_VIDEO IS NOT NULL), igual criterio de
--     "publicado" que ya usa HD_GET_ARTICULOS_XPROCESO (EXISTS version con ESTADO='Publicado').
--   - Ventana de 30 dias: FECHA_HORA >= DATEADD(-30 DAY TO CURRENT_DATE), mismo criterio que
--     PROC_GET_DASH_DES_CALIDAD (dashboardDesarrollo). Periodo anterior: los 30 dias previos a esos
--     (DATEADD(-60 DAY TO CURRENT_DATE) hasta el inicio del periodo actual), sin precedente exacto
--     en el sistema para "periodo anterior" -- definido por simetria con el mismo criterio de 30d.
--
-- "Consultas de uso": por decision explicita del desarrollador (no hay fuente real en el sistema
-- hoy -- se reviso ARTICULOS_HELPDESK/ARTICULOS_HELPDESK_VERSIONES y no existe contador de vistas),
-- esta columna NO se calcula en este procedure todavia -- queda 100% hardcodeada en el JS del
-- formulario ("15 (65%)" fijo para todas las filas) hasta que exista un dato real (tarea futura).
--
-- "Prioridad" (de documentar, por proceso -- NO es el campo PRIORIDAD individual de cada ticket):
-- metrica nueva de este change, sin precedente en el sistema. Formula acordada con el desarrollador:
--   1. Tercil de volumen de tickets de los ultimos 30 dias entre los procesos con al menos 1 ticket
--      en ese periodo (tercio superior = nivel 3/ALTA, medio = nivel 2/MEDIA, inferior = nivel
--      1/BAJA).
--   2. Si la guia de usuario no esta publicada, sube un nivel.
--   3. Si ADEMAS la guia tecnica tampoco esta publicada, sube un nivel mas (tope nivel 5/CRITICA).
--   Escala final 1..5 -> BAJA/MEDIA/ALTA/URGENTE/CRITICA (misma paleta de prioridad de
--   plantilla.js/ESTILOS_PRIORIDAD, sin usar "SIN ASIGNAR" -- reservado a tickets sin prioridad
--   asignada, no aplica a esta metrica agregada por proceso).

CREATE OR ALTER PROCEDURE PROC_GET_PROCESOS_DASHD (
    P_DUMMY INTEGER
)
RETURNS (
    COD_PROCESO_SISTEMA INTEGER,
    NOMBRE_PROCESO VARCHAR(100),
    MODULO VARCHAR(40),
    TICKETS_30D INTEGER,
    TENDENCIA VARCHAR(5),
    GUIA_USUARIO VARCHAR(10),
    GUIA_TECNICA VARCHAR(10),
    VIDEO VARCHAR(10),
    PRIORIDAD VARCHAR(10),
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_FECHA_DESDE_ACTUAL DATE;
DECLARE VARIABLE V_FECHA_DESDE_ANTERIOR DATE;
DECLARE VARIABLE V_COD_PROCESO INTEGER;
DECLARE VARIABLE V_TICKETS_30D_ANT INTEGER;
DECLARE VARIABLE V_TOTAL_PROCESOS INTEGER;
DECLARE VARIABLE V_LIMITE_SUP INTEGER;
DECLARE VARIABLE V_LIMITE_MED INTEGER;
DECLARE VARIABLE V_POSICION INTEGER;
DECLARE VARIABLE V_NIVEL INTEGER;
BEGIN
  V_FECHA_DESDE_ACTUAL = DATEADD(-30 DAY TO CURRENT_DATE);
  V_FECHA_DESDE_ANTERIOR = DATEADD(-60 DAY TO CURRENT_DATE);
  V_POSICION = 0;

  SELECT COUNT(*)
  FROM (
    SELECT R.COD_PROCESO_SISTEMA
    FROM RECLAMOS R
    WHERE R.FECHA_HORA >= :V_FECHA_DESDE_ACTUAL
      AND R.COD_PROCESO_SISTEMA IS NOT NULL
    GROUP BY R.COD_PROCESO_SISTEMA
  ) T
  INTO :V_TOTAL_PROCESOS;

  V_LIMITE_SUP = CAST(CEIL(V_TOTAL_PROCESOS / 3.0) AS INTEGER);
  V_LIMITE_MED = CAST(CEIL(2.0 * V_TOTAL_PROCESOS / 3.0) AS INTEGER);

  FOR
    SELECT P.COD_PROCESO_SISTEMA, P.NOMBRE, COUNT(R.COD_RECLAMO)
    FROM PROCESOS_SISTEMAS P
    JOIN RECLAMOS R ON R.COD_PROCESO_SISTEMA = P.COD_PROCESO_SISTEMA
    WHERE R.FECHA_HORA >= :V_FECHA_DESDE_ACTUAL
    GROUP BY P.COD_PROCESO_SISTEMA, P.NOMBRE
    ORDER BY COUNT(R.COD_RECLAMO) DESC
    INTO :COD_PROCESO_SISTEMA, :NOMBRE_PROCESO, :TICKETS_30D
  DO
  BEGIN
    V_COD_PROCESO = COD_PROCESO_SISTEMA;
    V_POSICION = V_POSICION + 1;

    SELECT COUNT(*)
    FROM RECLAMOS R
    WHERE R.COD_PROCESO_SISTEMA = :V_COD_PROCESO
      AND R.FECHA_HORA >= :V_FECHA_DESDE_ANTERIOR
      AND R.FECHA_HORA < :V_FECHA_DESDE_ACTUAL
    INTO :V_TICKETS_30D_ANT;

    IF (TICKETS_30D > V_TICKETS_30D_ANT) THEN
      TENDENCIA = 'SUBE';
    ELSE IF (TICKETS_30D < V_TICKETS_30D_ANT) THEN
      TENDENCIA = 'BAJA';
    ELSE
      TENDENCIA = 'IGUAL';

    SELECT CASE
        WHEN P.MODULO_CENTRAL = 1 THEN 'Central'
        WHEN P.MODULO_COMPRAS = 1 THEN 'Compras'
        WHEN P.MODULO_CONTABILIDAD = 1 THEN 'Contabilidad'
        WHEN P.MODULO_FONDOS = 1 THEN 'Fondos'
        WHEN P.MODULO_LEGAJOS = 1 THEN 'Legajos'
        WHEN P.MODULO_PARQUE = 1 THEN 'Parque'
        WHEN P.MODULO_PERSONAL = 1 THEN 'Personal'
        WHEN P.MODULO_STOCK = 1 THEN 'Stock'
        WHEN P.MODULO_VENTAS = 1 THEN 'Ventas'
        WHEN P.MODULO_VISITAS = 1 THEN 'Visitas'
        WHEN P.MODULO_FUNERARIA = 1 THEN 'Funeraria'
        WHEN P.MODULO_SERVICIOS_SOCIALES = 1 THEN 'Servicios Sociales'
        WHEN P.MODULO_ESTADISTICA = 1 THEN 'Estadistica'
        WHEN P.MODULO_EVALUACIONES = 1 THEN 'Evaluaciones'
        WHEN P.MODULO_SANATORIO = 1 THEN 'Sanatorio'
        ELSE NULL
      END
    FROM PROCESOS_SISTEMAS P
    WHERE P.COD_PROCESO_SISTEMA = :V_COD_PROCESO
    INTO :MODULO;

    SELECT CASE
        WHEN EXISTS (
          SELECT 1 FROM ARTICULOS_HELPDESK A
          JOIN ARTICULOS_HELPDESK_VERSIONES V ON V.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
          WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO AND A.AUDIENCIA IN (0, 2)
            AND V.ESTADO = 'Publicado'
        ) THEN 'Publicada'
        WHEN EXISTS (
          SELECT 1 FROM ARTICULOS_HELPDESK A
          WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO AND A.AUDIENCIA IN (0, 2)
        ) THEN 'Borrador'
        ELSE 'Falta'
      END
    FROM RDB$DATABASE
    INTO :GUIA_USUARIO;

    SELECT CASE
        WHEN EXISTS (
          SELECT 1 FROM ARTICULOS_HELPDESK A
          JOIN ARTICULOS_HELPDESK_VERSIONES V ON V.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
          WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO AND A.AUDIENCIA IN (1, 2)
            AND V.ESTADO = 'Publicado'
        ) THEN 'Publicada'
        WHEN EXISTS (
          SELECT 1 FROM ARTICULOS_HELPDESK A
          WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO AND A.AUDIENCIA IN (1, 2)
        ) THEN 'Borrador'
        ELSE 'Falta'
      END
    FROM RDB$DATABASE
    INTO :GUIA_TECNICA;

    SELECT CASE
        WHEN EXISTS (
          SELECT 1 FROM ARTICULOS_HELPDESK A
          JOIN ARTICULOS_HELPDESK_VERSIONES V ON V.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
          WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO AND A.URL_VIDEO IS NOT NULL
            AND V.ESTADO = 'Publicado'
        ) THEN 'Publicada'
        WHEN EXISTS (
          SELECT 1 FROM ARTICULOS_HELPDESK A
          WHERE A.COD_PROCESO_SISTEMA = :V_COD_PROCESO AND A.URL_VIDEO IS NOT NULL
        ) THEN 'Borrador'
        ELSE 'Falta'
      END
    FROM RDB$DATABASE
    INTO :VIDEO;

    IF (V_POSICION <= V_LIMITE_SUP) THEN
      V_NIVEL = 3;
    ELSE IF (V_POSICION <= V_LIMITE_MED) THEN
      V_NIVEL = 2;
    ELSE
      V_NIVEL = 1;

    IF (GUIA_USUARIO <> 'Publicada') THEN
      V_NIVEL = V_NIVEL + 1;
    IF (GUIA_USUARIO <> 'Publicada' AND GUIA_TECNICA <> 'Publicada') THEN
      V_NIVEL = V_NIVEL + 1;
    IF (V_NIVEL > 5) THEN
      V_NIVEL = 5;

    PRIORIDAD = CASE V_NIVEL
        WHEN 1 THEN 'BAJA'
        WHEN 2 THEN 'MEDIA'
        WHEN 3 THEN 'ALTA'
        WHEN 4 THEN 'URGENTE'
        ELSE 'CRITICA'
      END;

    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    SUSPEND;
  END
END
