-- Change: ba-mistareas-encurso-filtro-limite-permisos
-- Tarea JKmate: #6142 -- validar dueno de la tarea al reordenar/mover de columna (misTareas/validacion-dueno-tarea)
--
-- SET_ORDEN_KANBAN_ASIGNACION agrega la validacion de que P_COD_DESARROLLADOR coincide con
-- V_COD_DESARROLLADOR_TAREA (ya se consulta de ASIGNACION_JK3 al inicio del procedure, sin cambios
-- en esa consulta) antes de aplicar cualquier cambio de estado/orden/columna. Reutiliza el mismo
-- contrato de error que el procedure ya devuelve (RESULTADO/MENSAJE, sin tocar nombres ni tipos de
-- columnas existentes -- ver misTareas/validacion-dueno-tarea spec.md y design.md - Decision 4).
-- Firma sin cambios: mismos parametros y mismas columnas de salida.

CREATE OR ALTER PROCEDURE SET_ORDEN_KANBAN_ASIGNACION (
    P_COD_ASIGNACION_JK3 INTEGER,
    P_NUEVO_ESTADO VARCHAR(35),
    P_POSICION INTEGER,
    P_COD_DESARROLLADOR INTEGER
)
RETURNS (
    RESULTADO INTEGER,
    MENSAJE VARCHAR(300),
    ESTADO_ASIGNACION_EFECTIVO VARCHAR(35)
)
AS
DECLARE VARIABLE V_COD_DESARROLLADOR_TAREA INTEGER;
DECLARE VARIABLE V_ESTADO_ORIGEN VARCHAR(35);
DECLARE VARIABLE V_OK INTEGER;
DECLARE VARIABLE V_CANT_CON_ORDEN INTEGER;
DECLARE VARIABLE V_CONTADOR INTEGER;
DECLARE VARIABLE V_COD INTEGER;
DECLARE VARIABLE V_POSICION_DESTINO INTEGER;
BEGIN
  RESULTADO = 0;
  MENSAJE = '';

  SELECT A.COD_DESARROLLADOR, A.ESTADO_ASIGNACION
  FROM ASIGNACION_JK3 A
  WHERE A.COD_ASIGNACION_JK3 = :P_COD_ASIGNACION_JK3
  INTO :V_COD_DESARROLLADOR_TAREA, :V_ESTADO_ORIGEN;

  -- Validacion de dueno (misTareas/validacion-dueno-tarea): ninguna otra rama de este procedure se
  -- ejecuta si la tarea no pertenece a quien la invoca -- ni cambio de columna, ni reordenamiento.
  IF (:V_COD_DESARROLLADOR_TAREA IS DISTINCT FROM :P_COD_DESARROLLADOR) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE = 'La tarea no pertenece al desarrollador.';
    SUSPEND;
    EXIT;
  END

  -- Cambio de columna: delega en CAMBIAR_ESTADO_ASIGNACION (misma transaccion) -- puede forzar
  -- FINALIZADA si AVANCE >= 100 sin importar P_NUEVO_ESTADO (Decision 3 de design.md)
  IF (P_NUEVO_ESTADO IS NOT NULL AND P_NUEVO_ESTADO <> V_ESTADO_ORIGEN) THEN
  BEGIN
    SELECT OK FROM CAMBIAR_ESTADO_ASIGNACION(:P_COD_ASIGNACION_JK3, :P_NUEVO_ESTADO, :P_COD_DESARROLLADOR)
    INTO :V_OK;
  END

  SELECT A.ESTADO_ASIGNACION
  FROM ASIGNACION_JK3 A
  WHERE A.COD_ASIGNACION_JK3 = :P_COD_ASIGNACION_JK3
  INTO :ESTADO_ASIGNACION_EFECTIVO;

  -- Materializacion perezosa (Decision 2): si ninguna otra fila de la columna destino tiene
  -- ORDEN_KANBAN todavia, materializar contiguo todo el resto de la columna en el orden "natural"
  -- (FECHA_COMPROMISO, PRIORIDAD -- mismo criterio nuevo de GET_ASIGNACION_DESARROLLADORES),
  -- dejando el 0 libre para la tarjeta movida (que se reinserta despues en la posicion pedida).
  SELECT COUNT(*)
  FROM ASIGNACION_JK3 A
  WHERE A.COD_DESARROLLADOR = :V_COD_DESARROLLADOR_TAREA
    AND A.ESTADO_ASIGNACION = :ESTADO_ASIGNACION_EFECTIVO
    AND A.ORDEN_KANBAN IS NOT NULL
    AND A.COD_ASIGNACION_JK3 <> :P_COD_ASIGNACION_JK3
  INTO :V_CANT_CON_ORDEN;

  IF (COALESCE(:V_CANT_CON_ORDEN, 0) = 0) THEN
  BEGIN
    V_CONTADOR = 0;
    FOR
      SELECT A.COD_ASIGNACION_JK3
      FROM ASIGNACION_JK3 A
      LEFT JOIN GET_ACTUAL_HORARIOS_DES(:V_COD_DESARROLLADOR_TAREA) R
        ON R.COD_ASIGNACION_JK3 = A.COD_ASIGNACION_JK3
      WHERE A.COD_DESARROLLADOR = :V_COD_DESARROLLADOR_TAREA
        AND A.ESTADO_ASIGNACION = :ESTADO_ASIGNACION_EFECTIVO
        AND A.COD_ASIGNACION_JK3 <> :P_COD_ASIGNACION_JK3
      ORDER BY
        IIF(COALESCE(R.COD_ASIGNACION_JK3, 0) = 0, 1, 0),
        A.FECHA_COMPROMISO ASC NULLS LAST,
        A.PRIORIDAD DESC NULLS LAST,
        A.FECHA_HORA_CREA DESC,
        A.COD_ASIGNACION_JK3 DESC
      INTO :V_COD
    DO
    BEGIN
      UPDATE ASIGNACION_JK3 SET ORDEN_KANBAN = :V_CONTADOR WHERE COD_ASIGNACION_JK3 = :V_COD;
      V_CONTADOR = V_CONTADOR + 1;
    END
  END

  -- Reinsertar la tarjeta movida en la posicion pedida (0-based) y reindexar la columna destino
  -- de forma contigua, sin huecos ni duplicados (excluye la tarjeta movida, la reinserta en su
  -- lugar y renumera desde 0). Sin cambios: la posicion la elige el usuario con el drag, no se
  -- recalcula por fecha/prioridad.
  V_POSICION_DESTINO = COALESCE(:P_POSICION, 0);
  IF (V_POSICION_DESTINO < 0) THEN
    V_POSICION_DESTINO = 0;

  V_CONTADOR = 0;
  FOR
    SELECT A.COD_ASIGNACION_JK3
    FROM ASIGNACION_JK3 A
    WHERE A.COD_DESARROLLADOR = :V_COD_DESARROLLADOR_TAREA
      AND A.ESTADO_ASIGNACION = :ESTADO_ASIGNACION_EFECTIVO
      AND A.COD_ASIGNACION_JK3 <> :P_COD_ASIGNACION_JK3
    ORDER BY A.ORDEN_KANBAN ASC
    INTO :V_COD
  DO
  BEGIN
    IF (V_CONTADOR = V_POSICION_DESTINO) THEN
    BEGIN
      UPDATE ASIGNACION_JK3 SET ORDEN_KANBAN = :V_CONTADOR WHERE COD_ASIGNACION_JK3 = :P_COD_ASIGNACION_JK3;
      V_CONTADOR = V_CONTADOR + 1;
    END
    UPDATE ASIGNACION_JK3 SET ORDEN_KANBAN = :V_CONTADOR WHERE COD_ASIGNACION_JK3 = :V_COD;
    V_CONTADOR = V_CONTADOR + 1;
  END

  IF (V_POSICION_DESTINO >= V_CONTADOR) THEN
    UPDATE ASIGNACION_JK3 SET ORDEN_KANBAN = :V_CONTADOR WHERE COD_ASIGNACION_JK3 = :P_COD_ASIGNACION_JK3;

  RESULTADO = 1;
  MENSAJE = 'Orden actualizado correctamente.';
  SUSPEND;
END
