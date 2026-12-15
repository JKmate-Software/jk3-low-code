-- Change: rg-caps-iniciar-atencion-teleconsulta | Task: 1.2 | Server: manual | Aplicado: 2026-10-20
-- Change: rg-caps-iniciar-atencion-teleconsulta | Task: 1.2
-- Base destino: DESARROLLO (FUTURO64NUEVO.FDB). Requiere 00 aplicado. Despues se prueba en la base de
--   testing de CAPS (PUBLICACION3.FDB), donde las columnas de TURNOS ya existen.
-- Objeto NUEVO (no existe en la base): no requiere rollback/.
-- Inverso: DROP PROCEDURE PROC_INICIAR_ATENCION_TURNO;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INICIAR_ATENCION_TURNO (
  P_COD_TURNO INTEGER,
  P_COD_USUARIO INTEGER)
RETURNS (
  RESULTADO SMALLINT,
  MENSAJE_ERROR VARCHAR(500))
AS
/*
  Nombre: PROC_INICIAR_ATENCION_TURNO
  Descripcion: Marca el inicio de la atencion medica de un turno (boton "Iniciar atencion" de
    Teleconsulta, PRJ_CAPS). Si recepcion no marco la llegada, la marca (ASISTIO, FECHA_ATENDIO,
    COD_USUARIO_ASISTIO, FECHA_INGRESO_SALA_CLIENTE) sin pisar valores existentes; carga
    FECHA_HORA_ASISTIO si esta vacia y deja CONSULTA_INICIADA = 1. Idempotente.
  Ultima modificacion: 2026-10-19 - change rg-caps-iniciar-atencion-teleconsulta
*/
DECLARE VARIABLE V_EXISTE SMALLINT;
DECLARE VARIABLE V_ANULADO SMALLINT;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  IF (:P_COD_TURNO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar el turno.';
    SUSPEND;
    EXIT;
  END

  V_EXISTE = 0;
  V_ANULADO = 0;

  SELECT 1,
         IIF(T.COD_USUARIO_ANULO IS NOT NULL OR COALESCE(T.ANULADO, 0) = 1, 1, 0)
  FROM TURNOS T
  WHERE T.COD_TURNO = :P_COD_TURNO
  INTO :V_EXISTE, :V_ANULADO;

  IF (COALESCE(:V_EXISTE, 0) = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El turno no existe.';
    SUSPEND;
    EXIT;
  END

  IF (:V_ANULADO = 1) THEN
  BEGIN
    MENSAJE_ERROR = 'El turno esta anulado; no se puede iniciar la atencion.';
    SUSPEND;
    EXIT;
  END

  /* Llegada del paciente: solo si recepcion no la marco */
  UPDATE TURNOS T SET
    T.ASISTIO = 1,
    T.COD_USUARIO_ASISTIO = COALESCE(T.COD_USUARIO_ASISTIO, :P_COD_USUARIO),
    T.FECHA_ATENDIO = COALESCE(T.FECHA_ATENDIO, CURRENT_TIMESTAMP),
    T.FECHA_INGRESO_SALA_CLIENTE = COALESCE(T.FECHA_INGRESO_SALA_CLIENTE, CURRENT_TIMESTAMP)
  WHERE T.COD_TURNO = :P_COD_TURNO
    AND (COALESCE(T.ASISTIO, 0) = 0 OR T.FECHA_ATENDIO IS NULL);

  /* Atencion del medico */
  UPDATE TURNOS T SET
    T.FECHA_HORA_ASISTIO = COALESCE(T.FECHA_HORA_ASISTIO, CURRENT_TIMESTAMP),
    T.CONSULTA_INICIADA = 1
  WHERE T.COD_TURNO = :P_COD_TURNO;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
