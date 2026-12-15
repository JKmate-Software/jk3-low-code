-- Tarea JKmate #6734 -- SP/WS reales para stat cards - Prioridad por tickets (Dashboard Doc. Procesos)
-- Change OpenSpec: ba-stats-prioridad-tickets-dashboard
--
-- Alimenta las 4 stat cards de HTMLBOX_STATS_PRIORIDAD_TICKETS, hoy con valores hardcodeados en
-- el HTML del control (abm/dashboardDocumentacionProcesos). Nombre con sufijo _DASHD (Dashboard
-- Documentacion): misma convencion ya acordada con el desarrollador para esta familia de objetos
-- del formulario (ver PROC_GET_PROCESOS_DASHD, db-scripts/.../aplicados/20261105-001-...sql).
--
-- Periodo: P_DIAS_PERIODO SMALLINT con default 30 (placeholder hasta que una tarea futura agregue
-- el selector semana/mes/todos -- ver design.md del change). El JS llama siempre con 30 por ahora.
--
-- Criterio de "guia publicada" (reusado tal cual de PROC_GET_PROCESOS_DASHD, mismo JOIN exacto):
-- EXISTS contra ARTICULOS_HELPDESK + ARTICULOS_HELPDESK_VERSIONES con AUDIENCIA IN (0,2) (guia de
-- usuario) y V.ESTADO = 'Publicado'.
--
-- Card 1 "Tickets en el periodo": TICKETS_PERIODO = total de RECLAMOS con COD_PROCESO_SISTEMA no
-- nulo en el periodo. PROCESOS_CON_TICKET = procesos distintos entre esos tickets.
--
-- Card 2 "Procesos con tickets sin guia": PROCESOS_SIN_GUIA = de los procesos con al menos un
-- ticket en el periodo, cuantos NO tienen guia de usuario publicada. PCT_PROCESOS_SIN_GUIA =
-- PROCESOS_SIN_GUIA / PROCESOS_CON_TICKET (redondeado, 0 si no hay procesos con ticket).
--
-- Card 3 "Consultas de uso evitables": alcance = tickets con COD_TIPO_TICKET = 2 ("CONSULTA DE
-- USO", confirmado via TIPOS_TICKET) en el periodo. CONSULTAS_EVITABLES = de esos, cuantos caen en
-- un proceso sin guia de usuario publicada. PCT_CONSULTAS_EVITABLES = CONSULTAS_EVITABLES / total
-- de consultas de uso del periodo (redondeado, 0 si no hay consultas de uso).
--
-- Card 4 "Guias publicadas este mes": GUIAS_USUARIO_MES / GUIAS_TECNICA_MES = articulos distintos
-- (AUDIENCIA IN (0,2) / IN (1,2) respectivamente) con alguna version publicada
-- (ARTICULOS_HELPDESK_VERSIONES.ESTADO = 'Publicado') cuya FECHA_PUBLICACION cae en el mes/anio
-- calendario actual. TOTAL_GUIAS_MES = suma de ambos (un articulo con AUDIENCIA = 2 cuenta en los
-- dos, igual que el "4 de usuario y 3 tecnica" del mock original). GUIAS_BORRADOR_PENDIENTE:
-- ARTICULOS_HELPDESK.ESTADO queda siempre en 'Borrador' por diseno (no se actualiza al publicar
-- una version, confirmado con query_database: los 193 articulos de la base tienen ESTADO =
-- 'Borrador'), asi que NO sirve como filtro -- se usa en cambio la ULTIMA version de cada articulo
-- (MAX(NRO_VERSION)): si esa version esta en ESTADO = 'Borrador', el articulo cuenta como pendiente
-- de revision. Alcance global (no limitado al periodo de 30 dias ni a procesos con tickets), por
-- ser un indicador de backlog de documentacion, no de actividad de tickets -- asuncion a confirmar
-- con el desarrollador en la verificacion manual (tasks.md 1.4/4.1).

CREATE OR ALTER PROCEDURE PROC_GET_STATS_PRIORIDAD_DASHD (
    P_DIAS_PERIODO SMALLINT = 30
)
RETURNS (
    TICKETS_PERIODO INTEGER,
    PROCESOS_CON_TICKET INTEGER,
    PROCESOS_SIN_GUIA INTEGER,
    PCT_PROCESOS_SIN_GUIA INTEGER,
    CONSULTAS_EVITABLES INTEGER,
    PCT_CONSULTAS_EVITABLES INTEGER,
    TOTAL_GUIAS_MES INTEGER,
    GUIAS_USUARIO_MES INTEGER,
    GUIAS_TECNICA_MES INTEGER,
    GUIAS_BORRADOR_PENDIENTE INTEGER
)
AS
DECLARE VARIABLE V_FECHA_DESDE DATE;
DECLARE VARIABLE V_TOTAL_CONSULTAS_USO INTEGER;
BEGIN
  V_FECHA_DESDE = DATEADD(-:P_DIAS_PERIODO DAY TO CURRENT_DATE);

  SELECT COUNT(*)
  FROM RECLAMOS R
  WHERE R.FECHA_HORA >= :V_FECHA_DESDE
    AND R.COD_PROCESO_SISTEMA IS NOT NULL
  INTO :TICKETS_PERIODO;

  SELECT COUNT(*)
  FROM (
    SELECT R.COD_PROCESO_SISTEMA
    FROM RECLAMOS R
    WHERE R.FECHA_HORA >= :V_FECHA_DESDE
      AND R.COD_PROCESO_SISTEMA IS NOT NULL
    GROUP BY R.COD_PROCESO_SISTEMA
  ) T
  INTO :PROCESOS_CON_TICKET;

  SELECT COUNT(*)
  FROM (
    SELECT R.COD_PROCESO_SISTEMA
    FROM RECLAMOS R
    WHERE R.FECHA_HORA >= :V_FECHA_DESDE
      AND R.COD_PROCESO_SISTEMA IS NOT NULL
    GROUP BY R.COD_PROCESO_SISTEMA
  ) T
  WHERE NOT EXISTS (
    SELECT 1 FROM ARTICULOS_HELPDESK A
    JOIN ARTICULOS_HELPDESK_VERSIONES V ON V.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
    WHERE A.COD_PROCESO_SISTEMA = T.COD_PROCESO_SISTEMA AND A.AUDIENCIA IN (0, 2)
      AND V.ESTADO = 'Publicado'
  )
  INTO :PROCESOS_SIN_GUIA;

  IF (PROCESOS_CON_TICKET > 0) THEN
    PCT_PROCESOS_SIN_GUIA = CAST(ROUND(100.0 * PROCESOS_SIN_GUIA / PROCESOS_CON_TICKET) AS INTEGER);
  ELSE
    PCT_PROCESOS_SIN_GUIA = 0;

  SELECT COUNT(*)
  FROM RECLAMOS R
  WHERE R.FECHA_HORA >= :V_FECHA_DESDE
    AND R.COD_PROCESO_SISTEMA IS NOT NULL
    AND R.COD_TIPO_TICKET = 2
  INTO :V_TOTAL_CONSULTAS_USO;

  SELECT COUNT(*)
  FROM RECLAMOS R
  WHERE R.FECHA_HORA >= :V_FECHA_DESDE
    AND R.COD_PROCESO_SISTEMA IS NOT NULL
    AND R.COD_TIPO_TICKET = 2
    AND NOT EXISTS (
      SELECT 1 FROM ARTICULOS_HELPDESK A
      JOIN ARTICULOS_HELPDESK_VERSIONES V ON V.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
      WHERE A.COD_PROCESO_SISTEMA = R.COD_PROCESO_SISTEMA AND A.AUDIENCIA IN (0, 2)
        AND V.ESTADO = 'Publicado'
    )
  INTO :CONSULTAS_EVITABLES;

  IF (V_TOTAL_CONSULTAS_USO > 0) THEN
    PCT_CONSULTAS_EVITABLES = CAST(ROUND(100.0 * CONSULTAS_EVITABLES / V_TOTAL_CONSULTAS_USO) AS INTEGER);
  ELSE
    PCT_CONSULTAS_EVITABLES = 0;

  SELECT COUNT(DISTINCT A.COD_ARTICULO_HELPDESK)
  FROM ARTICULOS_HELPDESK A
  JOIN ARTICULOS_HELPDESK_VERSIONES V ON V.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
  WHERE A.AUDIENCIA IN (0, 2)
    AND V.ESTADO = 'Publicado'
    AND EXTRACT(YEAR FROM V.FECHA_PUBLICACION) = EXTRACT(YEAR FROM CURRENT_DATE)
    AND EXTRACT(MONTH FROM V.FECHA_PUBLICACION) = EXTRACT(MONTH FROM CURRENT_DATE)
  INTO :GUIAS_USUARIO_MES;

  SELECT COUNT(DISTINCT A.COD_ARTICULO_HELPDESK)
  FROM ARTICULOS_HELPDESK A
  JOIN ARTICULOS_HELPDESK_VERSIONES V ON V.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
  WHERE A.AUDIENCIA IN (1, 2)
    AND V.ESTADO = 'Publicado'
    AND EXTRACT(YEAR FROM V.FECHA_PUBLICACION) = EXTRACT(YEAR FROM CURRENT_DATE)
    AND EXTRACT(MONTH FROM V.FECHA_PUBLICACION) = EXTRACT(MONTH FROM CURRENT_DATE)
  INTO :GUIAS_TECNICA_MES;

  TOTAL_GUIAS_MES = GUIAS_USUARIO_MES + GUIAS_TECNICA_MES;

  SELECT COUNT(*)
  FROM ARTICULOS_HELPDESK A
  WHERE EXISTS (
    SELECT 1 FROM ARTICULOS_HELPDESK_VERSIONES V
    WHERE V.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
      AND V.ESTADO = 'Borrador'
      AND V.NRO_VERSION = (
        SELECT MAX(V2.NRO_VERSION)
        FROM ARTICULOS_HELPDESK_VERSIONES V2
        WHERE V2.COD_ARTICULO_HELPDESK = A.COD_ARTICULO_HELPDESK
      )
  )
  INTO :GUIAS_BORRADOR_PENDIENTE;

  SUSPEND;
END
