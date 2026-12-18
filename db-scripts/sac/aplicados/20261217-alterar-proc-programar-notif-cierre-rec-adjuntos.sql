-- Change: dm-ticket-75773-sac-adjuntos-email-cierre | Task: 3.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-17
-- ALTER de PROC_PROGRAMAR_NOTIF_CIERRE_REC: misma firma (lo llaman CONTROL_FORM_10008120_CLICK y
-- CONTROL_FORM_10039735_CLICK de abm/sac). Cambia la logica: encola un evento de CIERREGESTIONSAC por
-- cada adjunto del mensaje con RUTA_REAL cargada (el servicio de notificaciones manda un archivo por
-- email), o uno solo sin adjunto. Cada evento lleva P_COD_MENSAJE_CLIENTE (ORDEN 1) y P_COD_ARCHIVO
-- (ORDEN 2; 0 sin adjunto). Validaciones y deduplicacion por mensaje, igual que la version anterior
-- (aplicados/20261029-proc-programar-notif-cierre-rec.sql).
-- Inverso: rollback/alterar-proc-programar-notif-cierre-rec-adjuntos-rollback.sql

SET TERM ^ ;

/*
  Nombre:               PROC_PROGRAMAR_NOTIF_CIERRE_REC
  Descripcion:          Encola la notificacion de cierre de gestion de un mensaje de reclamo
                        (EVENTOS_NOTIFICACIONES + PARAMS_EVENTOS_NOTIF): un evento por adjunto del
                        mensaje en ARCHIVOS_ADJUNTOS_SAC con RUTA_REAL cargada, o uno solo con
                        P_COD_ARCHIVO = 0 si no tiene adjuntos. Resuelve la plantilla por
                        EVENTO = 'CIERREGESTIONSAC'. No encola (RESULTADO = 0 + motivo) si la
                        plantilla no existe o esta inactiva, si el mensaje no pertenece a un
                        reclamo, si su estado no tiene CERRADO = 1, si el cliente no tiene email o
                        si el mensaje ya tiene algun evento de cierre encolado.
  Ultima modificacion:  2026-12-17 - un evento por adjunto (P_COD_ARCHIVO)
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
DECLARE VARIABLE COD_ARCHIVO             INTEGER;
DECLARE VARIABLE CANT_EVENTOS            INTEGER;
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

  CANT_EVENTOS = 0;

  -- Un evento por adjunto con archivo (el servicio adjunta un solo archivo por email).
  FOR SELECT A.COD_ARCHIVO
      FROM ARCHIVOS_ADJUNTOS_SAC A
      WHERE A.COD_MENSAJE_CLIENTE = :P_COD_MENSAJE_CLIENTE
        AND COALESCE(TRIM(A.RUTA_REAL), '') <> ''
      ORDER BY A.COD_ARCHIVO
      INTO :COD_ARCHIVO
  DO
  BEGIN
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

    INSERT INTO PARAMS_EVENTOS_NOTIF (
      COD_EVENTO_NOTIFICACION, COD_PLANTILLA_NOTIFICACION, ORDEN, VALOR_ENTERO, NOMBRE
    ) VALUES (
      :COD_EVENTO_NOTIFICACION, :COD_PLANTILLA, 2, :COD_ARCHIVO, 'P_COD_ARCHIVO'
    );

    CANT_EVENTOS = :CANT_EVENTOS + 1;
  END

  -- Sin adjuntos: un solo evento, sin archivo.
  IF (:CANT_EVENTOS = 0) THEN
  BEGIN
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

    INSERT INTO PARAMS_EVENTOS_NOTIF (
      COD_EVENTO_NOTIFICACION, COD_PLANTILLA_NOTIFICACION, ORDEN, VALOR_ENTERO, NOMBRE
    ) VALUES (
      :COD_EVENTO_NOTIFICACION, :COD_PLANTILLA, 2, 0, 'P_COD_ARCHIVO'
    );
  END

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
