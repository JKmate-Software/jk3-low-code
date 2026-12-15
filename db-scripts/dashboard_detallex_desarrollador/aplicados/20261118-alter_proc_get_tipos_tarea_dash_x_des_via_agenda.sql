/*
Nombre: PROC_GET_TIPOS_TAREA_DASH_X_DES
Descripción: Corrige la fuente de HORAS por tipo de tarea. La versión inicial sumaba
             (HORARIO_FIN - HORARIO_INICIO) * 24 de HORARIOS_DESARROLLADORES (vía ASIGNACION_JK3) --
             confirmado en vivo contra datos reales (categoría "Desarrollo" del desarrollador de
             prueba devolvía 650+ horas) que esos timestamps marcan el tiempo real (wall-clock)
             entre cambios de estado/porcentaje de la tarea, no horas efectivamente trabajadas (una
             tarea puede quedar "abierta" semanas mientras se trabaja en ella de forma intermitente).

             Fix: igual que HORAS_TRABAJADAS en PROC_GET_RESUMEN_DASH_X_DES (ya usado por este mismo
             formulario), la fuente real de horas trabajadas es la agenda (EVENTOS), sumando
             (FECHA_HASTA - FECHA_EVENTO) * 24 de los eventos del usuario (COD_USUARIO_CREADOR =
             P_COD_USUARIO, mismo dominio que el resto del procedure -- ya no hace falta resolver
             V_COD_DESARROLLADOR) con FECHA_HASTA cargada y FECHA_EVENTO en los últimos 30 días. El
             tipo de tarea de cada evento se resuelve vía EVENTOS.COD_ASIGNACION_JK3 ->
             ASIGNACION_JK3.COD_TIPO_ASIGNACION_JK3 (EVENTOS ya tiene su propio COD_ASIGNACION_JK3,
             no hace falta pasar por HORARIOS_DESARROLLADORES).
Última modificación: 2026-11-18 -- fix fuente de horas (agenda/EVENTOS en vez de
             HORARIOS_DESARROLLADORES), confirmado por el desarrollador contra datos reales (change
             OpenSpec ba-panel-tiempo-dash-x-desarrollador).
*/
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_TIPOS_TAREA_DASH_X_DES (
    P_COD_USUARIO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_TIPO_ASIGNACION_JK3 INTEGER,
    NOMBRE VARCHAR(100),
    HORAS NUMERIC(18, 3)
)
AS
DECLARE VARIABLE V_DESDE DATE;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;
  COD_TIPO_ASIGNACION_JK3 = NULL;
  NOMBRE = NULL;
  HORAS = 0;

  IF (P_COD_USUARIO IS NULL OR NOT EXISTS (
        SELECT 1 FROM USUARIOS WHERE COD_USUARIO = :P_COD_USUARIO
      )) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Usuario no encontrado';
    SUSPEND;
    EXIT;
  END

  V_DESDE = CURRENT_DATE - 30;

  FOR
    SELECT T.COD_TIPO_ASIGNACION_JK3, T.NOMBRE
    FROM TIPO_ASIGNACION_JK3 T
    ORDER BY T.NOMBRE
    INTO :COD_TIPO_ASIGNACION_JK3, :NOMBRE
  DO
  BEGIN
    SELECT COALESCE(SUM(CAST((EV.FECHA_HASTA - EV.FECHA_EVENTO) * 24 AS DECIMAL(18, 3))), 0)
    FROM EVENTOS EV
    JOIN ASIGNACION_JK3 A ON A.COD_ASIGNACION_JK3 = EV.COD_ASIGNACION_JK3
    WHERE A.COD_TIPO_ASIGNACION_JK3 = :COD_TIPO_ASIGNACION_JK3
      AND EV.COD_USUARIO_CREADOR = :P_COD_USUARIO
      AND EV.FECHA_HASTA IS NOT NULL
      AND CAST(EV.FECHA_EVENTO AS DATE) >= :V_DESDE
    INTO :HORAS;

    IF (HORAS IS NULL) THEN HORAS = 0;

    SUSPEND;
  END
END^

SET TERM ; ^
