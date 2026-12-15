-- Change: fl-admin-proyectos-correcciones-base | Task: 3.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-26
-- Change: fl-admin-proyectos-correcciones-base
-- PROC_GET_TAREAS_ACTIV_DEPEND: compara la actividad con COD_ACTIVIDAD_ENT (antes con
-- COD_TAREA_ENT), ofrece solo tareas-actividades planificadas en el proyecto (la FK compuesta
-- de PROYECTOS_TAREAS_DEPEND rechaza cualquier otra) y excluye el propio par.
-- Firma sin cambios (webservice getTareasActividadesFormAdminProy, browser BrowserDependencias).
-- Rollback: rollback/03-fix-proc-get-tareas-activ-depend-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_TAREAS_ACTIV_DEPEND (
    COD_PROYECTO_ENT INTEGER,
    COD_TAREA_ENT INTEGER,
    COD_ACTIVIDAD_ENT INTEGER
)
RETURNS (
    COD_TAREA INTEGER,
    TAREA VARCHAR(100),
    COD_ACTIVIDAD INTEGER,
    NOMBRE_ACTIVIDAD VARCHAR(100)
)
AS
/*
  Nombre: PROC_GET_TAREAS_ACTIV_DEPEND
  Descripcion: Tareas-actividades del proyecto que se pueden agregar como dependencia de
               (COD_TAREA_ENT, COD_ACTIVIDAD_ENT): las planificadas en el proyecto que aun no
               son dependencia, sin el propio par.
  Ultima modificacion: 2026-11-26 (change fl-admin-proyectos-correcciones-base)
*/
BEGIN
  FOR
    SELECT T.COD_TAREA, T.NOMBRE_TAREA, A.COD_ACTIVIDAD, A.NOMBRE_ACTIVIDAD
    FROM PROYECTOS_TAREAS_ACTIVIDADES PTA
    JOIN TAREAS_MODELOS T ON T.COD_TAREA = PTA.COD_TAREA
    JOIN ACTIVIDADES_MODELOS A ON A.COD_ACTIVIDAD = PTA.COD_ACTIVIDAD
    WHERE PTA.COD_PROYECTO = :COD_PROYECTO_ENT
      AND NOT (PTA.COD_TAREA IS NOT DISTINCT FROM :COD_TAREA_ENT
               AND PTA.COD_ACTIVIDAD IS NOT DISTINCT FROM :COD_ACTIVIDAD_ENT)
      AND NOT EXISTS (
        SELECT 1
        FROM PROYECTOS_TAREAS_DEPEND P
        WHERE P.COD_PROYECTO = :COD_PROYECTO_ENT
          AND P.COD_TAREA = :COD_TAREA_ENT
          AND P.COD_ACTIVIDAD = :COD_ACTIVIDAD_ENT
          AND P.DEPEND_COD_PROYECTO = :COD_PROYECTO_ENT
          AND P.DEPEND_COD_TAREA = PTA.COD_TAREA
          AND P.DEPEND_COD_ACTIVIDAD = PTA.COD_ACTIVIDAD)
    ORDER BY T.NOMBRE_TAREA, A.NOMBRE_ACTIVIDAD
    INTO :COD_TAREA, :TAREA, :COD_ACTIVIDAD, :NOMBRE_ACTIVIDAD
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
