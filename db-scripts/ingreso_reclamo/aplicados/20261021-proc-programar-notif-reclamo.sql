-- Change: dm-plantilla-email-alta-reclamo-autogestion | Task: 5.2 | Server: manual | Aplicado: 2026-10-21
-- Change: dm-plantilla-email-alta-reclamo-autogestion
-- SP que encola la notificacion email ALTARECLAMOAUTG (alta de solicitud desde autogestion,
-- abm/ingreso_reclamo). Lo llama guardarFormulario() despues de grabar el alta. Objeto nuevo: no
-- modifica ningun SP existente.
--
-- Requisito previo en la base destino: plantilla ALTARECLAMOAUTG cargada
-- (plantilla-notif-alta-reclamo-autogestion.sql). Sin ella devuelve RESULTADO = 0 y no encola.

SET TERM ^ ;

/*
  Nombre:               PROC_PROGRAMAR_NOTIF_RECLAMO
  Descripcion:          Encola la notificacion de alta de solicitud de autogestion de un reclamo
                        (EVENTOS_NOTIFICACIONES + PARAMS_EVENTOS_NOTIF). Resuelve la plantilla por
                        EVENTO = 'ALTARECLAMOAUTG'. No encola (RESULTADO = 0 + motivo) si la
                        plantilla no existe o esta inactiva, si el reclamo no existe o no es de
                        P_COD_CLIENTE, si el cliente no tiene email o si el reclamo ya tiene un
                        evento encolado.
  Ultima modificacion:  2026-10-21 - Diego Medina - creacion
*/
CREATE OR ALTER PROCEDURE PROC_PROGRAMAR_NOTIF_RECLAMO (
    P_COD_RECLAMO  INTEGER,
    P_COD_CLIENTE  INTEGER
)
RETURNS (
    RESULTADO      SMALLINT,
    MENSAJE_ERROR  VARCHAR(300)
)
AS
DECLARE VARIABLE COD_PLANTILLA           INTEGER;
DECLARE VARIABLE ACTIVO                  SMALLINT;
DECLARE VARIABLE COD_CLIENTE_RECLAMO     INTEGER;
DECLARE VARIABLE EMAIL                   VARCHAR(100);
DECLARE VARIABLE COD_EVENTO_NOTIFICACION INTEGER;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  SELECT FIRST 1 P.COD_PLANTILLA_NOTIFICACION, P.ACTIVO
  FROM PLANTILLAS_NOTIFICACIONES P
  WHERE P.EVENTO = 'ALTARECLAMOAUTG'
  INTO :COD_PLANTILLA, :ACTIVO;

  IF (:COD_PLANTILLA IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe la plantilla de notificacion ALTARECLAMOAUTG.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:ACTIVO, 0) <> 1) THEN
  BEGIN
    MENSAJE_ERROR = 'La plantilla de notificacion ALTARECLAMOAUTG esta inactiva.';
    SUSPEND;
    EXIT;
  END

  -- Cliente y email del primer mensaje del reclamo (el del alta), igual que PROC_GET_DATOS_NOTIF_RECLAMO.
  SELECT FIRST 1 M.COD_CLIENTE, TRIM(C.EMAIL)
  FROM DET_RECLAMOS_CLIENTES D
  INNER JOIN MENSAJES_CLIENTES M ON M.COD_MENSAJE_CLIENTE = D.COD_MENSAJE_CLIENTE
  INNER JOIN CLIENTES C          ON C.COD_CLIENTE = M.COD_CLIENTE
  WHERE D.COD_RECLAMO = :P_COD_RECLAMO
  ORDER BY D.FECHA_ORDEN
  INTO :COD_CLIENTE_RECLAMO, :EMAIL;

  IF (:COD_CLIENTE_RECLAMO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'El reclamo ' || COALESCE(CAST(:P_COD_RECLAMO AS VARCHAR(12)), 'NULL') || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF (:P_COD_CLIENTE IS NULL OR :COD_CLIENTE_RECLAMO <> :P_COD_CLIENTE) THEN
  BEGIN
    MENSAJE_ERROR = 'El reclamo ' || :P_COD_RECLAMO || ' no pertenece al cliente indicado.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:EMAIL, '') = '') THEN
  BEGIN
    MENSAJE_ERROR = 'El cliente del reclamo ' || :P_COD_RECLAMO || ' no tiene email cargado.';
    SUSPEND;
    EXIT;
  END

  IF (EXISTS(SELECT 1
             FROM PARAMS_EVENTOS_NOTIF X
             WHERE X.COD_PLANTILLA_NOTIFICACION = :COD_PLANTILLA
               AND X.NOMBRE = 'P_COD_RECLAMO'
               AND X.VALOR_ENTERO = :P_COD_RECLAMO)) THEN
  BEGIN
    MENSAJE_ERROR = 'El reclamo ' || :P_COD_RECLAMO || ' ya tiene la notificacion de alta encolada.';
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
    :COD_EVENTO_NOTIFICACION, :COD_PLANTILLA, 1, :P_COD_RECLAMO, 'P_COD_RECLAMO'
  );

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
