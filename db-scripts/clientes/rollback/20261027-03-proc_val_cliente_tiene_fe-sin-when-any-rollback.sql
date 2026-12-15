-- Rollback de pendientes/03-proc_val_cliente_tiene_fe-sin-when-any.sql
-- Estado previo de PROC_VAL_CLIENTE_TIENE_FE en DESARROLLO, extraido el 2026-10-27 con extract_ddl
-- (cuerpo ASCII, identico a la sentencia 2 de aplicados/20261027-01-prv_get_cliente_tiene_fe.sql).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_VAL_CLIENTE_TIENE_FE (
    P_COD_CLIENTE INTEGER
)
RETURNS (
    TIENE_FE SMALLINT,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_VAL_CLIENTE_TIENE_FE
  Descripcion: Webservice para los formularios de Clientes. Devuelve si el cliente tiene
               factura electronica emitida (TIENE_FE 1/0), delegando en PRV_GET_CLIENTE_TIENE_FE.
  Ultima modificacion: 2026-10-13 - ap-ticket-74936-bloqueo-nit-cliente-fe
*/
BEGIN
  TIENE_FE = 0;
  RESULTADO = 1;
  MENSAJE_ERROR = '';

  IF (P_COD_CLIENTE IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Falta el parametro P_COD_CLIENTE.';
    SUSPEND;
    EXIT;
  END

  EXECUTE PROCEDURE PRV_GET_CLIENTE_TIENE_FE (:P_COD_CLIENTE)
    RETURNING_VALUES :TIENE_FE;

  SUSPEND;

  WHEN ANY DO
  BEGIN
    TIENE_FE = 0;
    RESULTADO = 0;
    MENSAJE_ERROR = 'Error al verificar facturas electronicas del cliente.';
    SUSPEND;
  END
END^

SET TERM ; ^
