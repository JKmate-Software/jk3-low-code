-- Rollback: restaura PROC_INS_NOTIF_MSJ_TICKET a su definicion anterior a
-- ba-notif-asignado-cambio-estado-accion-ticket (sin P_ACCION_NUEVA ni el tipo 7).
-- Extraido vía extract_ddl (MCP jk3-CREAR) el 2026-12-15. Para revertir, ejecutar este bloque completo.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_NOTIF_MSJ_TICKET (
    P_COD_RECLAMO INTEGER,
    P_COD_MENSAJE_CLIENTE INTEGER,
    P_COD_USUARIO_DESTINO INTEGER,
    P_COD_CLIENTE_DESTINO INTEGER,
    P_TIPO_NOTIF SMALLINT,
    P_ESTADO_NUEVO VARCHAR(50)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  -- Ver comentario de arriba: un caller que llega via webservice manda NULL explicito, no omite el
  -- parametro -- el DEFAULT de la firma no alcanza a cubrir ese caso.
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
    MENSAJE_ERROR = 'No existe el tipo de notificacion indicado.';
    SUSPEND;
    EXIT;
  END

  IF (:P_TIPO_NOTIF = 1 AND :P_COD_MENSAJE_CLIENTE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Una notificacion de mensaje nuevo requiere P_COD_MENSAJE_CLIENTE.';
    SUSPEND;
    EXIT;
  END

  IF (:P_TIPO_NOTIF = 2 AND :P_ESTADO_NUEVO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Una notificacion de cambio de estado requiere P_ESTADO_NUEVO.';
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
END^

SET TERM ; ^
