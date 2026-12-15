-- Change OpenSpec: ba-notificaciones-campana-portal-tickets
-- Fix: el webservice PROC_INS_NOTIF_MSJ_TICKET (al agregarle @P_TIPO_NOTIF/@P_ESTADO_NUEVO a su
-- SSQL) ahora SIEMPRE manda un valor para esos parámetros -- NULL explícito para cualquier llamada
-- que no los informe (notificarMensajeNuevoACliente/AUsuario, "mensaje nuevo"), no los omite.
-- Firebird solo aplica el DEFAULT de un parámetro cuando el caller pasa MENOS argumentos que los
-- declarados -- un NULL explícito no dispara el default, por eso la validación de abajo
-- ("No existe el tipo de notificación indicado") rompía también para notificaciones de mensaje
-- nuevo, no solo para las de cambio de estado. Se corrige con COALESCE al entrar al procedure.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_NOTIF_MSJ_TICKET (
    P_COD_RECLAMO INTEGER,
    P_COD_MENSAJE_CLIENTE INTEGER,
    P_COD_USUARIO_DESTINO INTEGER,
    P_COD_CLIENTE_DESTINO INTEGER,
    P_TIPO_NOTIF SMALLINT DEFAULT 1,
    P_ESTADO_NUEVO VARCHAR(50) DEFAULT NULL
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  -- Ver comentario de arriba: un caller que llega vía webservice manda NULL explícito, no omite el
  -- parámetro -- el DEFAULT de la firma no alcanza a cubrir ese caso.
  P_TIPO_NOTIF = COALESCE(:P_TIPO_NOTIF, 1);

  IF ((:P_COD_USUARIO_DESTINO IS NULL AND :P_COD_CLIENTE_DESTINO IS NULL)
      OR (:P_COD_USUARIO_DESTINO IS NOT NULL AND :P_COD_CLIENTE_DESTINO IS NOT NULL)) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe informar exactamente un destino (usuario o cliente).';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1 FROM TIPO_NOTIF_TICKET T WHERE T.COD_TIPO_NOTIF = :P_TIPO_NOTIF)) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el tipo de notificación indicado.';
    SUSPEND;
    EXIT;
  END

  IF (:P_TIPO_NOTIF = 1 AND :P_COD_MENSAJE_CLIENTE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Una notificación de mensaje nuevo requiere P_COD_MENSAJE_CLIENTE.';
    SUSPEND;
    EXIT;
  END

  IF (:P_TIPO_NOTIF = 2 AND :P_ESTADO_NUEVO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Una notificación de cambio de estado requiere P_ESTADO_NUEVO.';
    SUSPEND;
    EXIT;
  END

  INSERT INTO NOTIF_MENSAJE_TICKET (
    COD_NOTIF_MENSAJE_TICKET,
    COD_RECLAMO,
    COD_MENSAJE_CLIENTE,
    COD_USUARIO_DESTINO,
    COD_CLIENTE_DESTINO,
    TIPO_NOTIF,
    ESTADO_NUEVO
  )
  VALUES (
    GEN_ID(GEN_NOTIF_MENSAJE_TICKET, 1),
    :P_COD_RECLAMO,
    :P_COD_MENSAJE_CLIENTE,
    :P_COD_USUARIO_DESTINO,
    :P_COD_CLIENTE_DESTINO,
    :P_TIPO_NOTIF,
    :P_ESTADO_NUEVO
  );

  RESULTADO = 1;
  SUSPEND;
END
^

SET TERM ; ^
