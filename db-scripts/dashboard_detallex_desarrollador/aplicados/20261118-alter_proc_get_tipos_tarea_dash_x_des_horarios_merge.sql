/*
Nombre: PROC_GET_TIPOS_TAREA_DASH_X_DES
Descripción: Segunda corrección de la fuente de horas por tipo de tarea (vuelve a
             HORARIOS_DESARROLLADORES, confirmado por el desarrollador contra GET_ACTUAL_HORARIOS_DES
             como referencia de la tabla correcta -- la corrección anterior había cambiado a EVENTOS/
             agenda, pero eso quedó descartado).

             Dos ajustes sobre la primera versión con HORARIOS_DESARROLLADORES (que sumaba
             (HORARIO_FIN - HORARIO_INICIO) * 24 de cada fila sin más):
             1) Excluye las filas cuya ASIGNACION_JK3.ES_DESCANSO = 1 (mismo criterio que
                GET_ACTUAL_HORARIOS_DES) -- la fila de 650+ horas detectada en la primera versión era
                justamente una asignación "Fin Jornada Laboral" con ES_DESCANSO = 1 mal categorizada
                bajo el tipo "Desarrollo", no trabajo real.
             2) Fusiona (merge) los intervalos [HORARIO_INICIO, HORARIO_FIN] que se solapan DENTRO
                del mismo tipo de tarea antes de sumar horas, para no duplicar tiempo real cuando el
                desarrollador tuvo varias tareas del mismo tipo abiertas en simultáneo (ej. 4 tareas
                de "Desarrollo" abiertas durante el mismo bloque real de 2 horas deben sumar 2h para
                "Desarrollo", no 8h). Entre tipos DISTINTOS no se reparte el tiempo solapado -- cada
                tipo con actividad en ese mismo bloque se lleva sus propias horas completas (decisión
                confirmada explícitamente por el desarrollador, no automática).
Última modificación: 2026-11-18 -- segunda corrección: vuelve a HORARIOS_DESARROLLADORES, excluye
             ES_DESCANSO y fusiona intervalos solapados por tipo de tarea (change OpenSpec
             ba-panel-tiempo-dash-x-desarrollador).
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
DECLARE VARIABLE V_COD_DESARROLLADOR INTEGER;
DECLARE VARIABLE V_DESDE_TS TIMESTAMP;
DECLARE VARIABLE V_HORARIO_INICIO TIMESTAMP;
DECLARE VARIABLE V_HORARIO_FIN TIMESTAMP;
DECLARE VARIABLE V_INICIO_CLIP TIMESTAMP;
DECLARE VARIABLE V_MERGE_INICIO TIMESTAMP;
DECLARE VARIABLE V_MERGE_FIN TIMESTAMP;
DECLARE VARIABLE V_HORAS NUMERIC(18, 3);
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

  SELECT FIRST 1 U.COD_DESARROLLADOR
  FROM USUARIOS U
  WHERE U.COD_USUARIO = :P_COD_USUARIO
  INTO :V_COD_DESARROLLADOR;

  V_DESDE_TS = CAST(CURRENT_DATE - 30 AS TIMESTAMP);

  FOR
    SELECT T.COD_TIPO_ASIGNACION_JK3, T.NOMBRE
    FROM TIPO_ASIGNACION_JK3 T
    ORDER BY T.NOMBRE
    INTO :COD_TIPO_ASIGNACION_JK3, :NOMBRE
  DO
  BEGIN
    V_HORAS = 0;
    V_MERGE_INICIO = NULL;
    V_MERGE_FIN = NULL;

    FOR
      SELECT H.HORARIO_INICIO, H.HORARIO_FIN
      FROM HORARIOS_DESARROLLADORES H
      JOIN ASIGNACION_JK3 A ON A.COD_ASIGNACION_JK3 = H.COD_ASIGNACION_JK3
      WHERE A.COD_TIPO_ASIGNACION_JK3 = :COD_TIPO_ASIGNACION_JK3
        AND H.COD_DESARROLLADOR = :V_COD_DESARROLLADOR
        AND COALESCE(A.ES_DESCANSO, 0) = 0
        AND H.HORARIO_FIN IS NOT NULL
        AND H.HORARIO_FIN >= :V_DESDE_TS
      ORDER BY H.HORARIO_INICIO
      INTO :V_HORARIO_INICIO, :V_HORARIO_FIN
    DO
    BEGIN
      V_INICIO_CLIP = V_HORARIO_INICIO;
      IF (V_INICIO_CLIP < V_DESDE_TS) THEN V_INICIO_CLIP = V_DESDE_TS;

      IF (V_HORARIO_FIN > V_INICIO_CLIP) THEN
      BEGIN
        IF (V_MERGE_INICIO IS NULL) THEN
        BEGIN
          V_MERGE_INICIO = V_INICIO_CLIP;
          V_MERGE_FIN = V_HORARIO_FIN;
        END
        ELSE IF (V_INICIO_CLIP <= V_MERGE_FIN) THEN
        BEGIN
          IF (V_HORARIO_FIN > V_MERGE_FIN) THEN V_MERGE_FIN = V_HORARIO_FIN;
        END
        ELSE
        BEGIN
          V_HORAS = V_HORAS + CAST((V_MERGE_FIN - V_MERGE_INICIO) * 24 AS DECIMAL(18, 3));
          V_MERGE_INICIO = V_INICIO_CLIP;
          V_MERGE_FIN = V_HORARIO_FIN;
        END
      END
    END

    IF (V_MERGE_INICIO IS NOT NULL) THEN
      V_HORAS = V_HORAS + CAST((V_MERGE_FIN - V_MERGE_INICIO) * 24 AS DECIMAL(18, 3));

    HORAS = V_HORAS;
    SUSPEND;
  END
END^

SET TERM ; ^
