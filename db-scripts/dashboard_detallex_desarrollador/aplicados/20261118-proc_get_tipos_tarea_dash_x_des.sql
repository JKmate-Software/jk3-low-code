/*
Nombre: PROC_GET_TIPOS_TAREA_DASH_X_DES
Descripción: Horas trabajadas por tipo de tarea (TIPO_ASIGNACION_JK3) de un desarrollador puntual,
             para el panel "En que se fue el tiempo" de abm/dashboardDetallexDesarrollador (change
             OpenSpec ba-panel-tiempo-dash-x-desarrollador). Recibe P_COD_USUARIO (mismo dominio que
             PROC_GET_RESUMEN_DASH_X_DES, ya usado por este formulario) y devuelve una fila por cada
             tipo de tarea existente en TIPO_ASIGNACION_JK3, con las horas trabajadas por ese
             desarrollador en los últimos 30 días (0 si no tiene horas cargadas en ese tipo). El
             porcentaje de cada categoría se calcula en el cliente (JS), no acá.

             Supuestos a confirmar con el desarrollador antes de ejecutar:
             - El usuario se resuelve a desarrollador vía USUARIOS.COD_DESARROLLADOR (mismo patrón
               que PROC_GET_RESUMEN_DASH_X_DES). Si no tiene desarrollador asociado, todas las
               categorías quedan en 0 horas (no es un error).
             - "Horas trabajadas" por tipo de tarea se calcula sumando, para cada
               HORARIOS_DESARROLLADORES del desarrollador cuyo HORARIO_FIN cayó en los últimos 30
               días, (HORARIO_FIN - HORARIO_INICIO) * 24 -- mismo patrón de cálculo de horas en horas
               (resta de timestamps * 24) que ya usa PROC_GET_RESUMEN_DASH_X_DES para
               HORAS_TRABAJADAS a partir de EVENTOS.
             - El tipo de tarea de cada HORARIOS_DESARROLLADORES se resuelve vía su
               ASIGNACION_JK3.COD_TIPO_ASIGNACION_JK3 (join por COD_ASIGNACION_JK3), según lo
               definido en design.md del change -- HORARIOS_DESARROLLADORES también tiene su propia
               columna COD_TIPO_ASIGNACION_JK3, pero no se usa acá para seguir la decisión ya tomada
               en el diseño.
             - Filas sin HORARIO_FIN (sesión todavía abierta) no suman horas -- mismo criterio que
               "tareas cerradas" en otros procedures de este formulario, que usan HORARIO_FIN como
               fecha de cierre/cómputo.
Última modificación: 2026-11-18 -- alta inicial (change OpenSpec ba-panel-tiempo-dash-x-desarrollador).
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

  SELECT FIRST 1 U.COD_DESARROLLADOR
  FROM USUARIOS U
  WHERE U.COD_USUARIO = :P_COD_USUARIO
  INTO :V_COD_DESARROLLADOR;

  FOR
    SELECT T.COD_TIPO_ASIGNACION_JK3, T.NOMBRE
    FROM TIPO_ASIGNACION_JK3 T
    ORDER BY T.NOMBRE
    INTO :COD_TIPO_ASIGNACION_JK3, :NOMBRE
  DO
  BEGIN
    SELECT COALESCE(SUM(CAST((H.HORARIO_FIN - H.HORARIO_INICIO) * 24 AS DECIMAL(18, 3))), 0)
    FROM HORARIOS_DESARROLLADORES H
    JOIN ASIGNACION_JK3 A ON A.COD_ASIGNACION_JK3 = H.COD_ASIGNACION_JK3
    WHERE A.COD_TIPO_ASIGNACION_JK3 = :COD_TIPO_ASIGNACION_JK3
      AND H.COD_DESARROLLADOR = :V_COD_DESARROLLADOR
      AND H.HORARIO_FIN IS NOT NULL
      AND CAST(H.HORARIO_FIN AS DATE) >= :V_DESDE
    INTO :HORAS;

    IF (HORAS IS NULL) THEN HORAS = 0;

    SUSPEND;
  END
END^

SET TERM ; ^
