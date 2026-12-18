-- Change: apc-tarea-7303-horarios-sin-tarea-al-detener | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-17
-- Change: apc-tarea-7303-horarios-sin-tarea-al-detener
-- Tarea JKmate: #7303 -- SET_DESCANSO_HORARIOS_DESA genera registros de horas sin tarea al detener
-- una tarea con otra en curso (misTareas/horarios-siempre-con-tarea).
--
-- Misma firma. Cambios:
--   1. Antes de tocar nada cuenta los horarios abiertos CON tarea del desarrollador, sin contar el
--      que se cierra (V_OTROS_ABIERTOS).
--   2. Si no queda ninguno y COD_ASIGNACION_JK3_PAUSA llega en NULL: RESULTADO = 0 + MENSAJE, sin
--      grabar nada.
--   3. Inserta la pausa solo si no queda ningun horario abierto con tarea. Reemplaza el chequeo
--      ESTA_DESCANSO, que solo miraba descansos abiertos: un descanso abierto sigue sin duplicarse.
--   4. Exito: RESULTADO = 1, MENSAJE = '' (antes siempre RESULTADO = 0).
-- Respaldo del cuerpo anterior: db-scripts/misTareas/rollback/set-descanso-horarios-sin-tarea-rollback.sql
-- Sin caracteres fuera de ISO8859_1 (trigger DDL_AUDITAR_DB).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE SET_DESCANSO_HORARIOS_DESA (
    COD_HORARIOS_DESARROLLADORES INTEGER,
    NOTA_FIN BLOB SUB_TYPE TEXT,
    PORCENTAJE_FIN NUMERIC(18, 3),
    ESTADO_ASIGNACION VARCHAR(35),
    COD_ASIGNACION_JK3_PAUSA INTEGER,
    IN_COD_DESARROLLADOR INTEGER
)
RETURNS (
    RESULTADO INTEGER,
    MENSAJE VARCHAR(300)
)
AS
/*
  Nombre: SET_DESCANSO_HORARIOS_DESA
  Descripcion: Cierra el horario COD_HORARIOS_DESARROLLADORES (detener/finalizar una tarea) y, si al
               desarrollador no le queda ningun horario abierto con tarea, abre la pausa
               COD_ASIGNACION_JK3_PAUSA. Nunca graba un horario sin tarea: si no queda nada abierto y
               no viene la pausa, devuelve RESULTADO = 0 sin modificar nada.
  Ultima modificacion: 2026-12-17 (tarea #7303)
*/
DECLARE VARIABLE COD_HORARIOS_DESARROLLADORES_D INTEGER;
DECLARE VARIABLE V_OTROS_ABIERTOS INTEGER;
BEGIN
   RESULTADO = 1;
   MENSAJE = '';

    -- Horarios abiertos con tarea que siguen abiertos despues de cerrar el indicado (tarea de
    -- trabajo o descanso). Los horarios sin tarea no cuentan: no sostienen la regla de "siempre hay
    -- una tarea o un descanso activo".
    SELECT COUNT(*)
    FROM HORARIOS_DESARROLLADORES H
    WHERE H.COD_DESARROLLADOR = :IN_COD_DESARROLLADOR
      AND H.HORARIO_FIN IS NULL
      AND H.COD_ASIGNACION_JK3 IS NOT NULL
      AND H.COD_HORARIOS_DESARROLLADORES <> COALESCE(:COD_HORARIOS_DESARROLLADORES, -1)
    INTO :V_OTROS_ABIERTOS;

    IF (COALESCE(:V_OTROS_ABIERTOS, 0) = 0 AND :COD_ASIGNACION_JK3_PAUSA IS NULL) THEN
    BEGIN
      RESULTADO = 0;
      MENSAJE = 'No quedaría ninguna tarea ni descanso en curso: elegí un motivo de pausa. '
             || 'Si ves otra tarea en curso, recargá el tablero.';
      SUSPEND;
      EXIT;
    END

    UPDATE ASIGNACION_JK3 SET
    ESTADO_ASIGNACION= :ESTADO_ASIGNACION
    WHERE COD_ASIGNACION_JK3 = (SELECT C.COD_ASIGNACION_JK3 FROM HORARIOS_DESARROLLADORES C WHERE C.COD_HORARIOS_DESARROLLADORES = :COD_HORARIOS_DESARROLLADORES  )  ;

    IF (:ESTADO_ASIGNACION = 'FINALIZA DESARROLLO') THEN
          UPDATE ASIGNACION_JK3 SET
          ESTADO_ASIGNACION= :ESTADO_ASIGNACION
           WHERE COD_ASIGNACION_JK3 IN (
             SELECT S.COD_ASIGNACION_JK3_RE FROM  SOLICITUD_ASIGNACION_JK3 S WHERE  S.COD_ASIGNACION_JK3 = (SELECT C.COD_ASIGNACION_JK3 FROM HORARIOS_DESARROLLADORES C WHERE C.COD_HORARIOS_DESARROLLADORES = :COD_HORARIOS_DESARROLLADORES  )
    );

    UPDATE HORARIOS_DESARROLLADORES SET
    HORARIO_FIN= current_timestamp,
    ESTADO_ASIGNACION = :ESTADO_ASIGNACION,
    PORCENTAJE_FIN  = :PORCENTAJE_FIN,
    NOTA_FIN  = :NOTA_FIN
    WHERE COD_HORARIOS_DESARROLLADORES = :COD_HORARIOS_DESARROLLADORES ;

    -- Solo se abre la pausa si no queda ninguna tarea ni descanso en curso (antes alcanzaba con que
    -- no hubiera un descanso abierto, y con otra tarea en curso se insertaba un horario sin tarea).
    IF (COALESCE(:V_OTROS_ABIERTOS, 0) = 0) THEN
    BEGIN
      COD_HORARIOS_DESARROLLADORES_D = GEN_ID(GEN_COD_HORARIOS_DESA, 1);

      INSERT INTO HORARIOS_DESARROLLADORES
      (COD_HORARIOS_DESARROLLADORES,COD_ASIGNACION_JK3,HORARIO_INICIO,NOTA,COD_DESARROLLADOR,ESTADO_ASIGNACION,PORCENTAJE_INI,PORCENTAJE_FIN,NOTA_FIN)
      VALUES (:COD_HORARIOS_DESARROLLADORES_D,:COD_ASIGNACION_JK3_PAUSA,current_timestamp,'',:IN_COD_DESARROLLADOR,'INICIADA',0,0,'');
    END

    SUSPEND;
  END^

SET TERM ; ^
