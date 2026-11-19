-- Change: (sin change - pedido directo plantilla BIENVENIDACONTRATO) | Task: - | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-03
-- Webservice creado: PROC_PROGRAMAR_NOTIF_BIENV_CTR (COD_METODO_WEBSERVICE 111741974), linkeado a abm/autorizar_contrato_credito (111161009).
-- SP que encola la notificacion email BIENVENIDACONTRATO (carta de bienvenida) para un contrato de
-- PRE_CONTRATOS. Se llama desde abm/autorizar_contrato_credito (111161009), funcion
-- enviarCorreoIvanMartinez de BTN_AUTORIZAR_CLICK, con P_COD_CONTRATO = COD_PRE_CONTRATO de la grilla.
-- Objeto nuevo: no modifica ningun SP existente.
--
-- Requisitos previos en la base destino: plantilla BIENVENIDACONTRATO cargada
-- (02-plantilla-notif-bienvenida-contrato.sql; sin ella devuelve RESULTADO = 0 y no encola) y
-- PROC_GET_EVENTO_NOTIF_PEND con el reporte por evento (04-alter-proc-get-evento-notif-pend-reporte-evento.sql;
-- sin el, el evento sale con el reporte fijo de la plantilla).
-- Reporte adjunto: el mismo que imprime la ficha (PROC_GET_FORMATO_CONTRATO), grabado en
-- EVENTOS_NOTIFICACIONES.COD_REPORTE_WEB.
-- Despues de aplicarlo: crear el webservice PROC_PROGRAMAR_NOTIF_BIENV_CTR desde este procedure
-- (crear_webservice_desde_procedure, linkeado a 111161009).
-- Inverso: DROP PROCEDURE PROC_PROGRAMAR_NOTIF_BIENV_CTR;
--          (antes, borrar el webservice PROC_PROGRAMAR_NOTIF_BIENV_CTR y sacar la llamada del JS)

SET TERM ^ ;

/*
  Nombre:               PROC_PROGRAMAR_NOTIF_BIENV_CTR
  Descripcion:          Encola la carta de bienvenida de un contrato (EVENTOS_NOTIFICACIONES +
                        PARAMS_EVENTOS_NOTIF). Resuelve la plantilla por EVENTO = 'BIENVENIDACONTRATO'.
                        No encola (RESULTADO = 0 + motivo) si la plantilla no existe o esta inactiva,
                        si el contrato no existe o esta anulado, si el cliente no tiene email o si el
                        contrato ya tiene la carta encolada.
                        El reporte adjunto es el que PROC_GET_FORMATO_CONTRATO resuelve para el
                        contrato. La plantilla le pasa al reporte solo COD_PRE_CONTRATO: si el
                        reporte resuelto no existe o no recibe ese parametro, el evento queda sin
                        reporte propio (usa el de la plantilla) y MENSAJE_ERROR lo avisa con
                        RESULTADO = 1.
  Ultima modificacion:  2026-11-02 - creacion
*/
CREATE OR ALTER PROCEDURE PROC_PROGRAMAR_NOTIF_BIENV_CTR (
    P_COD_CONTRATO  INTEGER
)
RETURNS (
    RESULTADO      SMALLINT,
    MENSAJE_ERROR  VARCHAR(500)
)
AS
DECLARE VARIABLE COD_PLANTILLA           INTEGER;
DECLARE VARIABLE ACTIVO                  SMALLINT;
DECLARE VARIABLE COD_CONTRATO            INTEGER;
DECLARE VARIABLE ANULADO                 SMALLINT;
DECLARE VARIABLE EMAIL                   VARCHAR(100);
DECLARE VARIABLE COD_EVENTO_NOTIFICACION INTEGER;
DECLARE VARIABLE REPORTE_JK3             VARCHAR(100);
DECLARE VARIABLE COD_REPORTE_WEB         INTEGER;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  SELECT FIRST 1 P.COD_PLANTILLA_NOTIFICACION, P.ACTIVO
  FROM PLANTILLAS_NOTIFICACIONES P
  WHERE P.EVENTO = 'BIENVENIDACONTRATO'
  INTO :COD_PLANTILLA, :ACTIVO;

  IF (:COD_PLANTILLA IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe la plantilla de notificacion BIENVENIDACONTRATO.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:ACTIVO, 0) <> 1) THEN
  BEGIN
    MENSAJE_ERROR = 'La plantilla de notificacion BIENVENIDACONTRATO esta inactiva.';
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 P.COD_CONTRATO, P.ANULADO, TRIM(C.EMAIL)
  FROM PRE_CONTRATOS P
  INNER JOIN CLIENTES C ON C.COD_CLIENTE = P.COD_CLIENTE
  WHERE P.COD_CONTRATO = :P_COD_CONTRATO
  INTO :COD_CONTRATO, :ANULADO, :EMAIL;

  IF (:COD_CONTRATO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el contrato ' || COALESCE(CAST(:P_COD_CONTRATO AS VARCHAR(12)), 'NULL') || '.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:ANULADO, 0) = 1) THEN
  BEGIN
    MENSAJE_ERROR = 'El contrato ' || :COD_CONTRATO || ' esta anulado: no se envia la carta de bienvenida.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:EMAIL, '') = '') THEN
  BEGIN
    MENSAJE_ERROR = 'El cliente del contrato ' || :COD_CONTRATO || ' no tiene email cargado.';
    SUSPEND;
    EXIT;
  END

  IF (EXISTS(SELECT 1
             FROM PARAMS_EVENTOS_NOTIF X
             WHERE X.COD_PLANTILLA_NOTIFICACION = :COD_PLANTILLA
               AND X.NOMBRE = 'P_COD_CONTRATO'
               AND X.VALOR_ENTERO = :P_COD_CONTRATO)) THEN
  BEGIN
    MENSAJE_ERROR = 'El contrato ' || :P_COD_CONTRATO || ' ya tiene la carta de bienvenida encolada.';
    SUSPEND;
    EXIT;
  END

  -- Mismo reporte que imprime la ficha del contrato.
  SELECT FIRST 1 F.REPORTE_JK3
  FROM PROC_GET_FORMATO_CONTRATO(:P_COD_CONTRATO, NULL) F
  WHERE F.RESULTADO = 1
  INTO :REPORTE_JK3;

  -- Solo se usa si existe y recibe COD_PRE_CONTRATO (el unico parametro que la plantilla le pasa).
  SELECT FIRST 1 R.COD_REPORTE_WEB
  FROM REPORTES_WEB R
  WHERE R.NOMBRE = :REPORTE_JK3
    AND EXISTS(SELECT 1
               FROM REPORTES_WEB_WEBSERVICES W
               INNER JOIN PARAMS_METODOS_WEBSERV X ON X.COD_METODO_WEBSERVICE = W.COD_METODO_WEBSERVICE
               WHERE W.COD_REPORTE_WEB = R.COD_REPORTE_WEB
                 AND UPPER(TRIM(X.NOMBRE)) = 'COD_PRE_CONTRATO')
  INTO :COD_REPORTE_WEB;

  IF (:COD_REPORTE_WEB IS NULL) THEN
    MENSAJE_ERROR = 'El reporte del contrato (' || COALESCE(:REPORTE_JK3, 'sin resolver') ||
                    ') no existe o no recibe COD_PRE_CONTRATO: se adjunta el reporte de la plantilla.';

  COD_EVENTO_NOTIFICACION = GEN_ID(GEN_EVENTOS_NOTIFICACIONES, 1);

  INSERT INTO EVENTOS_NOTIFICACIONES (
    COD_EVENTO_NOTIFICACION, COD_PLANTILLA_NOTIFICACION, FECHA_HORA_CARGA, FECHA_HORA_PROGRAMACION,
    COD_REPORTE_WEB
  ) VALUES (
    :COD_EVENTO_NOTIFICACION, :COD_PLANTILLA, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP,
    :COD_REPORTE_WEB                         -- NULL = usa PLANTILLAS_NOTIFICACIONES.COD_REPORTE_WEB
  );

  INSERT INTO PARAMS_EVENTOS_NOTIF (
    COD_EVENTO_NOTIFICACION, COD_PLANTILLA_NOTIFICACION, ORDEN, VALOR_ENTERO, NOMBRE
  ) VALUES (
    :COD_EVENTO_NOTIFICACION, :COD_PLANTILLA, 1, :P_COD_CONTRATO, 'P_COD_CONTRATO'
  );

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
