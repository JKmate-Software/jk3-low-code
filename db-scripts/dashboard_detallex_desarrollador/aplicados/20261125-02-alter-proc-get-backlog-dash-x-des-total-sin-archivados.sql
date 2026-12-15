-- Nombre: PROC_GET_BACKLOG_DASH_X_DES
-- Descripcion: Agrega la columna de salida EN_CURSO (cantidad de asignaciones del desarrollador
--   con un registro abierto en HORARIOS_DESARROLLADORES, HORARIO_FIN IS NULL -- mismo criterio
--   que GET_ACTUAL_HORARIOS_DES/GET_ASIGNACION_DESARROLLADORES usan para marcar una tarea como
--   "actual"/en curso). TOTAL_TAREAS pasa a ser exactamente la suma de las 4 categorias visibles
--   del panel (pendiente por iniciar + iniciado + reabierta + en curso), sin deduplicar entre
--   categorias y sin contar ARCHIVADO ni ningun otro ESTADO_ASIGNACION sin stat-card propia (antes
--   el total incluia cualquier estado distinto de FINALIZADA/FINALIZA DESARROLLO, lo que inflaba
--   el total con asignaciones que no aparecen en ninguna parte visible del panel -- ampliacion de
--   alcance confirmada por el desarrollador durante el apply, ver
--   openspec/changes/ba-corregir-conteo-tareas-dashboard-desarrollador).
-- Ultima modificacion: Tarea JKmate #6942 -- openspec/changes/ba-corregir-conteo-tareas-dashboard-desarrollador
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

  -- Backlog = todas las asignaciones del desarrollador como responsable en uno de los 3 estados
  -- que este panel muestra, tengan o no ticket asociado. EN_CURSO es una dimension aparte (no un
  -- ESTADO_ASIGNACION): cuenta asignaciones con un registro abierto en HORARIOS_DESARROLLADORES,
  -- por lo que una tarea puede contar en EN_CURSO y en otra categoria a la vez (no se deduplica).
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
  WHERE A.COD_DESARROLLADOR_RESP = :P_COD_DESARROLLADOR
  INTO :PENDIENTE_POR_INICIAR, :INICIADO, :REABIERTA, :EN_CURSO;

  PENDIENTE_POR_INICIAR = COALESCE(PENDIENTE_POR_INICIAR, 0);
  INICIADO = COALESCE(INICIADO, 0);
  REABIERTA = COALESCE(REABIERTA, 0);
  EN_CURSO = COALESCE(EN_CURSO, 0);
  TOTAL_TAREAS = PENDIENTE_POR_INICIAR + INICIADO + REABIERTA + EN_CURSO;

  SUSPEND;
END^

SET TERM ; ^
