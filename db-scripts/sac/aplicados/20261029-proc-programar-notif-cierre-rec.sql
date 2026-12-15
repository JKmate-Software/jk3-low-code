-- Change: dm-sac-notif-email-cierre-gestion | Task: 4.1 | Base: desarrollo | Modo: manual | Aplicado: 2026-10-29
-- SP que encola la notificacion email CIERREGESTIONSAC cuando una actualizacion de gestion del SAC
-- (CONTROL_FORM_10008120_CLICK, despues de GuardarTicketSac) deja el reclamo en un estado con
-- RESULTADOS_RECLAMOS.CERRADO = 1. Objeto nuevo: no modifica ningun SP existente.
--
-- Requisito previo en la base destino: plantilla CIERREGESTIONSAC cargada
-- (plantilla-notif-cierre-gestion-sac.sql). Sin ella devuelve RESULTADO = 0 y no encola.
-- Inverso: DROP PROCEDURE PROC_PROGRAMAR_NOTIF_CIERRE_REC;
--          (antes, borrar el webservice PROC_PROGRAMAR_NOTIF_CIERRE_REC y sacar la llamada del JS)

SET TERM ^ ;

/*
  Nombre:               PROC_PROGRAMAR_NOTIF_CIERRE_REC
  Descripcion:          Encola la notificacion de cierre de gestion de un mensaje de reclamo
                        (EVENTOS_NOTIFICACIONES + PARAMS_EVENTOS_NOTIF). Resuelve la plantilla por
                        EVENTO = 'CIERREGESTIONSAC'. No encola (RESULTADO = 0 + motivo) si la
                        plantilla no existe o esta inactiva, si el mensaje no pertenece a un
                        reclamo, si su estado no tiene CERRADO = 1, si el cliente no tiene email o
                        si el mensaje ya tiene un evento encolado.
  Ultima modificacion:  2026-10-29 - creacion
*/
CREATE OR ALTER PROCEDURE PROC_PROGRAMAR_NOTIF_CIERRE_REC (
    P_COD_MENSAJE_CLIENTE  INTEGER
)
RETURNS (
    RESULTADO      SMALLINT,
    MENSAJE_ERROR  VARCHAR(500)
)
AS
DECLARE VARIABLE COD_PLANTILLA           INTEGER;
DECLARE VARIABLE ACTIVO                  SMALLINT;
DECLARE VARIABLE COD_RECLAMO             INTEGER;
DECLARE VARIABLE CERRADO                 SMALLINT;
DECLARE VARIABLE EMAIL                   VARCHAR(100);
DECLARE VARIABLE COD_EVENTO_NOTIFICACION INTEGER;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  SELECT FIRST 1 P.COD_PLANTILLA_NOTIFICACION, P.ACTIVO
  FROM PLANTILLAS_NOTIFICACIONES P
  WHERE P.EVENTO = 'CIERREGESTIONSAC'
  INTO :COD_PLANTILLA, :ACTIVO;

  IF (:COD_PLANTILLA IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe la plantilla de notificacion CIERREGESTIONSAC.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:ACTIVO, 0) <> 1) THEN
  BEGIN
    MENSAJE_ERROR = 'La plantilla de notificacion CIERREGESTIONSAC esta inactiva.';
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 D.COD_RECLAMO, R.CERRADO, TRIM(C.EMAIL)
  FROM DET_RECLAMOS_CLIENTES D
  INNER JOIN MENSAJES_CLIENTES M    ON M.COD_MENSAJE_CLIENTE = D.COD_MENSAJE_CLIENTE
  INNER JOIN CLIENTES C             ON C.COD_CLIENTE = M.COD_CLIENTE
  LEFT  JOIN RESULTADOS_RECLAMOS R  ON R.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  WHERE D.COD_MENSAJE_CLIENTE = :P_COD_MENSAJE_CLIENTE
  INTO :COD_RECLAMO, :CERRADO, :EMAIL;

  IF (:COD_RECLAMO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'El mensaje ' || COALESCE(CAST(:P_COD_MENSAJE_CLIENTE AS VARCHAR(12)), 'NULL') ||
                    ' no pertenece a ningun reclamo.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:CERRADO, 0) <> 1) THEN
  BEGIN
    MENSAJE_ERROR = 'El estado de la gestion ' || :COD_RECLAMO || ' no la cierra: no se notifica.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:EMAIL, '') = '') THEN
  BEGIN
    MENSAJE_ERROR = 'El cliente de la gestion ' || :COD_RECLAMO || ' no tiene email cargado.';
    SUSPEND;
    EXIT;
  END

  IF (EXISTS(SELECT 1
             FROM PARAMS_EVENTOS_NOTIF X
             WHERE X.COD_PLANTILLA_NOTIFICACION = :COD_PLANTILLA
               AND X.NOMBRE = 'P_COD_MENSAJE_CLIENTE'
               AND X.VALOR_ENTERO = :P_COD_MENSAJE_CLIENTE)) THEN
  BEGIN
    MENSAJE_ERROR = 'El mensaje ' || :P_COD_MENSAJE_CLIENTE || ' ya tiene la notificacion de cierre encolada.';
    SUSPEND;
    EXIT;
  END

  COD_EVENTO_NOTIFICACION = GEN_ID(GEN_EVENTOS_NOTIFICACIONES, 1);

  INSERT INTO EVENTOS_NOTIFICACIONES (
    COD_EVENTO_NOTIFICACION, COD_PLANTILLA_NOTIFICACION, FECHA_HORA_CARGA, FECHA_HORA_PROGRAMACION
  ) VALUES (
    :COD_EVENTO_NOTIFICACION, :COD_PLANTILLA, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
  );

  INSERT INTO PARAMS_EVENTOS_NOTIF (
    COD_EVENTO_NOTIFICACION, COD_PLANTILLA_NOTIFICACION, ORDEN, VALOR_ENTERO, NOMBRE
  ) VALUES (
    :COD_EVENTO_NOTIFICACION, :COD_PLANTILLA, 1, :P_COD_MENSAJE_CLIENTE, 'P_COD_MENSAJE_CLIENTE'
  );

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
