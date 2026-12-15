-- Change: fl-admin-proyectos-correcciones-base | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-26
-- Change: fl-admin-proyectos-correcciones-base
-- Corrige PROC_AM_SPRINTS_TAREAS_ACTIV: FECHA_FIN en la modificacion, alta completa,
-- validaciones (claves, fechas, sprint del proyecto) y salida MENSAJE_ERROR.
-- Firma de entrada sin cambios (webservice actualizarSprintsTareasAct).
-- Rollback: rollback/01-fix-proc-am-sprints-tareas-activ-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_AM_SPRINTS_TAREAS_ACTIV (
    COD_PROYECTO INTEGER,
    COD_TAREA INTEGER,
    COD_ACTIVIDAD INTEGER,
    COD_SPRINT INTEGER,
    FECHA_INICIO DATE,
    FECHA_FIN DATE,
    ESTADO VARCHAR(50),
    DURACION_ESTIMADA INTEGER,
    DURACION_REAL INTEGER,
    HORA_INICIO TIMESTAMP,
    HORA_FIN TIMESTAMP,
    OBSERVACIONES BLOB SUB_TYPE 1
)
RETURNS (
    RESULTADO INTEGER,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_AM_SPRINTS_TAREAS_ACTIV
  Descripcion: Alta o modificacion de la programacion de una tarea-actividad del proyecto
               en un sprint (SPRINTS_TAREAS_ACTIVIDADES). Valida claves, fechas y que el
               sprint sea del proyecto. Los errores de la base (FK compuesta a
               PROYECTOS_TAREAS_ACTIVIDADES, truncamiento de ESTADO) se propagan.
  Ultima modificacion: 2026-11-26 (change fl-admin-proyectos-correcciones-base)
*/
DECLARE VARIABLE EXISTE INTEGER;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  IF (COD_PROYECTO IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta el proyecto (COD_PROYECTO).';
    SUSPEND;
    EXIT;
  END

  IF (COD_SPRINT IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta el sprint (COD_SPRINT).';
    SUSPEND;
    EXIT;
  END

  IF (COD_TAREA IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta la tarea (COD_TAREA).';
    SUSPEND;
    EXIT;
  END

  IF (COD_ACTIVIDAD IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta la actividad (COD_ACTIVIDAD).';
    SUSPEND;
    EXIT;
  END

  IF (FECHA_INICIO IS NOT NULL AND FECHA_FIN IS NOT NULL AND FECHA_FIN < FECHA_INICIO) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'La fecha de fin no puede ser anterior a la fecha de inicio.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1 FROM PROYECTOS_SPRINTS PS
                  WHERE PS.COD_SPRINT = :COD_SPRINT
                    AND PS.COD_PROYECTO = :COD_PROYECTO)) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'El sprint ' || COD_SPRINT || ' no pertenece al proyecto ' || COD_PROYECTO || '.';
    SUSPEND;
    EXIT;
  END

  EXISTE = 0;
  SELECT FIRST 1 1
  FROM SPRINTS_TAREAS_ACTIVIDADES S
  WHERE S.COD_PROYECTO = :COD_PROYECTO
    AND S.COD_SPRINT = :COD_SPRINT
    AND S.COD_TAREA = :COD_TAREA
    AND S.COD_ACTIVIDAD = :COD_ACTIVIDAD
  INTO :EXISTE;

  IF (COALESCE(EXISTE, 0) = 0) THEN
  BEGIN
    INSERT INTO SPRINTS_TAREAS_ACTIVIDADES (
      COD_PROYECTO, COD_SPRINT, COD_TAREA, COD_ACTIVIDAD,
      FECHA_INICIO, FECHA_FIN, ESTADO, DURACION_ESTIMADA, DURACION_REAL,
      HORA_INICIO, HORA_FIN, OBSERVACIONES)
    VALUES (
      :COD_PROYECTO, :COD_SPRINT, :COD_TAREA, :COD_ACTIVIDAD,
      :FECHA_INICIO, :FECHA_FIN, COALESCE(:ESTADO, 'No iniciado'), :DURACION_ESTIMADA, :DURACION_REAL,
      :HORA_INICIO, :HORA_FIN, :OBSERVACIONES);
  END
  ELSE
  BEGIN
    UPDATE SPRINTS_TAREAS_ACTIVIDADES S
    SET S.FECHA_INICIO = :FECHA_INICIO,
        S.FECHA_FIN = :FECHA_FIN,
        S.ESTADO = COALESCE(:ESTADO, S.ESTADO),
        S.DURACION_ESTIMADA = :DURACION_ESTIMADA,
        S.DURACION_REAL = :DURACION_REAL,
        S.HORA_INICIO = :HORA_INICIO,
        S.HORA_FIN = :HORA_FIN,
        S.OBSERVACIONES = :OBSERVACIONES
    WHERE S.COD_PROYECTO = :COD_PROYECTO
      AND S.COD_SPRINT = :COD_SPRINT
      AND S.COD_TAREA = :COD_TAREA
      AND S.COD_ACTIVIDAD = :COD_ACTIVIDAD;
  END

  SUSPEND;
END^

SET TERM ; ^
