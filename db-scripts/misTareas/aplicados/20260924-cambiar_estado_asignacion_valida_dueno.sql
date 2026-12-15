-- Change: ba-mistareas-encurso-filtro-limite-permisos
-- Tarea JKmate: #6142 -- validar dueno de la tarea al iniciar/detener/mover (misTareas/validacion-dueno-tarea)
--
-- CAMBIAR_ESTADO_ASIGNACION agrega la validacion de que P_COD_DESARROLLADOR coincide con el
-- COD_DESARROLLADOR real de la fila en ASIGNACION_JK3 antes de aplicar el cambio de estado. Si no
-- coincide, no se ejecuta el UPDATE y se informa el error en la fila devuelta (ver
-- misTareas/validacion-dueno-tarea spec.md, contrato RESULTADO/MENSAJE_ERROR de
-- firebird-conventions).
--
-- NOTA sobre la firma: el procedure hoy solo devuelve "OK INTEGER" (sin contrato RESULTADO/
-- MENSAJE_ERROR alguno) -- se agregan RESULTADO y MENSAJE_ERROR como columnas de salida NUEVAS,
-- manteniendo OK sin cambios de comportamiento en el caso exitoso (sigue en 1), porque
-- SET_ORDEN_KANBAN_ASIGNACION ya hace "SELECT OK FROM CAMBIAR_ESTADO_ASIGNACION(...) INTO :V_OK"
-- por nombre de columna. Esto es una columna agregada (aditiva), no un reemplazo de la firma
-- existente -- confirmar antes de aplicar, ya que proposal.md - Impact habia estimado este cambio
-- como "sin tocar la firma", y agregar RESULTADO/MENSAJE_ERROR es indispensable para cumplir el
-- contrato de error que exige spec.md de validacion-dueno-tarea.

CREATE OR ALTER PROCEDURE CAMBIAR_ESTADO_ASIGNACION (
    P_COD_ASIGNACION_JK3 INTEGER,
    P_NUEVO_ESTADO VARCHAR(35),
    P_COD_DESARROLLADOR INTEGER
)
RETURNS (
    OK INTEGER,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_AVANCE NUMERIC(17, 3);
DECLARE VARIABLE V_ESTADO_FINAL VARCHAR(35);
DECLARE VARIABLE V_COD_DESARROLLADOR_TAREA INTEGER;
BEGIN
  SELECT A.COD_DESARROLLADOR
  FROM ASIGNACION_JK3 A
  WHERE A.COD_ASIGNACION_JK3 = :P_COD_ASIGNACION_JK3
  INTO :V_COD_DESARROLLADOR_TAREA;

  IF (:V_COD_DESARROLLADOR_TAREA IS DISTINCT FROM :P_COD_DESARROLLADOR) THEN
  BEGIN
    OK = 0;
    RESULTADO = 0;
    MENSAJE_ERROR = 'La tarea no pertenece al desarrollador.';
  END
  ELSE
  BEGIN
    SELECT COALESCE(MAX(H.PORCENTAJE_FIN), 0)
    FROM HORARIOS_DESARROLLADORES H
    WHERE H.COD_ASIGNACION_JK3 = :P_COD_ASIGNACION_JK3
      AND H.COD_DESARROLLADOR = :P_COD_DESARROLLADOR
    INTO :V_AVANCE;

    IF (:V_AVANCE >= 100) THEN
      V_ESTADO_FINAL = 'FINALIZADA';
    ELSE
      V_ESTADO_FINAL = :P_NUEVO_ESTADO;

    UPDATE ASIGNACION_JK3
    SET ESTADO_ASIGNACION = :V_ESTADO_FINAL
    WHERE COD_ASIGNACION_JK3 = :P_COD_ASIGNACION_JK3;

    OK = 1;
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
  END

  SUSPEND;
END
