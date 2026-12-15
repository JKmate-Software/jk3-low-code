-- Change: ap-ticket-74936-bloqueo-nit-cliente-fe | Task: 1.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-27
-- Modifica PROC_VAL_CLIENTE_TIENE_FE (creado en 20261027-01-prv_get_cliente_tiene_fe.sql):
-- saca el bloque WHEN ANY DO para que cualquier excepcion de la base se propague al backend,
-- que la captura y la loguea. El contrato RESULTADO/MENSAJE_ERROR queda solo para la validacion
-- de parametros.
-- Respaldo: rollback/03-proc_val_cliente_tiene_fe-sin-when-any-rollback.sql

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
               Las excepciones de la base no se capturan: se propagan al llamador.
  Ultima modificacion: 2026-10-27 - ap-ticket-74936-bloqueo-nit-cliente-fe (sin WHEN ANY)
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
END^

SET TERM ; ^
