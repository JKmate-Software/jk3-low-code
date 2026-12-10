-- Change: dm-ticket-75495-alerta-contacto-consulta-mostrador | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-09
/*
  Change:   dm-ticket-75495-alerta-contacto-consulta-mostrador (ticket JKmate #75495)
  Destino:  DESARROLLO
  Objeto:   PROCEDURE PROC_SET_DESAC_ALERT_MEN_CLI (nuevo en DESARROLLO)
  Motivo:   el webservice PROC_SET_DESAC_ALERT_MEN_CLI (11185170) ya existe en DESARROLLO pero el SP
            no. Se copia sin cambios desde la base del cliente (omsasersoc-test; identico en oasis-test)
            para no divergir de la firma que usan el webservice y los formularios del cliente.
            Nota: PCOD_CATEGORIA_MENSAJE recibe el COD_MENSAJE_CLIENTE (nombre heredado).
  Inverso:  DROP PROCEDURE PROC_SET_DESAC_ALERT_MEN_CLI;
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_DESAC_ALERT_MEN_CLI (
  PCOD_CATEGORIA_MENSAJE INTEGER,
  PLEIDO SMALLINT,
  PCOD_USUARIO_CANCELO_ALARMA INTEGER
)
RETURNS (
  RESULTADO INTEGER
)
AS
BEGIN
  RESULTADO = 0;

  IF (PCOD_CATEGORIA_MENSAJE IS NULL) THEN
  BEGIN
    RESULTADO = -1;
    SUSPEND;
    EXIT;
  END

  UPDATE MENSAJES_CLIENTES MC
  SET MC.LEIDO = :PLEIDO,
    MC.COD_USUARIO_CANCELO_ALARMA = :PCOD_USUARIO_CANCELO_ALARMA,
    MC.FECHA_CANCELO_ALARMA = CURRENT_TIMESTAMP
  WHERE MC.COD_MENSAJE_CLIENTE = :PCOD_CATEGORIA_MENSAJE;

  IF (ROW_COUNT > 0) THEN
    RESULTADO = 1;
  ELSE
    RESULTADO = 0;

  SUSPEND;
END^

SET TERM ; ^
