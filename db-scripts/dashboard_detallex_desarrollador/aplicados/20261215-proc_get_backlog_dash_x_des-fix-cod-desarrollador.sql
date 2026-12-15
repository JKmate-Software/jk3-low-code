-- Change: ba-fix-backlog-dash-desarrollador-nulo | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-15
-- Change: openspec/changes/ba-fix-backlog-dash-desarrollador-nulo/
-- Tarea JKmate #7224: corrige el filtro de PROC_GET_BACKLOG_DASH_X_DES para que cuente las
-- asignaciones por el desarrollador actual/asignado (COD_DESARROLLADOR), igual que
-- GET_ASIGNACION_DESARROLLADORES y GET_ACTUAL_HORARIOS_DES, en vez de COD_DESARROLLADOR_RESP
-- (que puede quedar NULL y subcontar el backlog real del desarrollador).
-- Rollback: rollback/proc_get_backlog_dash_x_des-rollback.sql (DDL original, filtra por
-- COD_DESARROLLADOR_RESP).
-- Para revertir manualmente sin el rollback: cambiar de nuevo
-- "WHERE A.COD_DESARROLLADOR = :P_COD_DESARROLLADOR" a
-- "WHERE A.COD_DESARROLLADOR_RESP = :P_COD_DESARROLLADOR" abajo.
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_BACKLOG_DASH_X_DES (
    P_COD_DESARROLLADOR INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    PENDIENTE_POR_INICIAR INTEGER,
    INICIADO INTEGER,
    REABIERTA INTEGER,
    EN_CURSO INTEGER,
    TOTAL_TAREAS INTEGER
)
AS
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;
  PENDIENTE_POR_INICIAR = 0;
  INICIADO = 0;
  REABIERTA = 0;
  EN_CURSO = 0;
  TOTAL_TAREAS = 0;

  IF (P_COD_DESARROLLADOR IS NULL OR NOT EXISTS (
        SELECT 1 FROM DESARROLLADORES WHERE COD_DESARROLLADOR = :P_COD_DESARROLLADOR
      )) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Desarrollador no encontrado';
    SUSPEND;
    EXIT;
  END

  -- Backlog = todas las asignaciones donde el desarrollador es el actual/asignado
  -- (COD_DESARROLLADOR), en uno de los 3 estados que este panel muestra, tengan o no ticket
  -- asociado, independientemente de si COD_DESARROLLADOR_RESP esta seteado. Mismo criterio que
  -- GET_ASIGNACION_DESARROLLADORES y GET_ACTUAL_HORARIOS_DES. EN_CURSO es una dimension aparte (no
  -- un ESTADO_ASIGNACION): cuenta asignaciones con un registro abierto en
  -- HORARIOS_DESARROLLADORES, por lo que una tarea puede contar en EN_CURSO y en otra categoria a
  -- la vez (no se deduplica).
  SELECT
    COUNT(CASE WHEN A.ESTADO_ASIGNACION = 'POR INICIAR' THEN 1 END),
    COUNT(CASE WHEN A.ESTADO_ASIGNACION = 'INICIADA' THEN 1 END),
    COUNT(CASE WHEN A.ESTADO_ASIGNACION = 'REABIERTO' THEN 1 END),
    COUNT(CASE WHEN EXISTS (
      SELECT 1 FROM HORARIOS_DESARROLLADORES H
      WHERE H.COD_ASIGNACION_JK3 = A.COD_ASIGNACION_JK3
        AND H.COD_DESARROLLADOR = :P_COD_DESARROLLADOR
        AND H.HORARIO_FIN IS NULL
    ) THEN 1 END)
  FROM ASIGNACION_JK3 A
  WHERE A.COD_DESARROLLADOR = :P_COD_DESARROLLADOR
  INTO :PENDIENTE_POR_INICIAR, :INICIADO, :REABIERTA, :EN_CURSO;

  PENDIENTE_POR_INICIAR = COALESCE(PENDIENTE_POR_INICIAR, 0);
  INICIADO = COALESCE(INICIADO, 0);
  REABIERTA = COALESCE(REABIERTA, 0);
  EN_CURSO = COALESCE(EN_CURSO, 0);
  TOTAL_TAREAS = PENDIENTE_POR_INICIAR + INICIADO + REABIERTA + EN_CURSO;

  SUSPEND;
END^

SET TERM ; ^
