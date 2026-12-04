-- Change: fl-admin-proyectos-correcciones-base | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-26
-- Change: fl-admin-proyectos-correcciones-base
-- PROC_GET_SPRINT_PARA_PRJ: devuelve solo sprints del proyecto (antes de todos los proyectos),
-- ordenados por FECHA_INICIO. Firma sin cambios (browser BrowserSprint).
-- Rollback: rollback/04-fix-proc-get-sprint-para-prj-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_SPRINT_PARA_PRJ (
    COD_PROYECTO_ENT INTEGER,
    COD_TAREA_ENT INTEGER,
    COD_ACTIVIDAD_ENT INTEGER
)
RETURNS (
    COD_SPRINT INTEGER,
    FECHA_INICIO DATE,
    FECHA_FIN DATE,
    DESCRIPCION VARCHAR(50)
)
AS
/*
  Nombre: PROC_GET_SPRINT_PARA_PRJ
  Descripcion: Sprints del proyecto en los que la tarea-actividad todavia no esta programada,
               ordenados por fecha de inicio.
  Ultima modificacion: 2026-11-26 (change fl-admin-proyectos-correcciones-base)
*/
BEGIN
  FOR
    SELECT T.COD_SPRINT, T.FECHA_INICIO, T.FECHA_FIN, T.DESCRIPCION
    FROM PROYECTOS_SPRINTS T
    WHERE T.COD_PROYECTO = :COD_PROYECTO_ENT
      AND NOT EXISTS (
        SELECT 1
        FROM SPRINTS_TAREAS_ACTIVIDADES P
        WHERE P.COD_PROYECTO = :COD_PROYECTO_ENT
          AND P.COD_TAREA = :COD_TAREA_ENT
          AND P.COD_ACTIVIDAD = :COD_ACTIVIDAD_ENT
          AND P.COD_SPRINT = T.COD_SPRINT)
    ORDER BY T.FECHA_INICIO
    INTO :COD_SPRINT, :FECHA_INICIO, :FECHA_FIN, :DESCRIPCION
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
