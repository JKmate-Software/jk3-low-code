-- Change: ap-ticket-74936-bloqueo-nit-cliente-fe | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-27
-- Change: ap-ticket-74936-bloqueo-nit-cliente-fe (Tarea JKmate #6326, Ticket #74936)
-- Objetos nuevos (no modifica nada existente):
--   * PRV_GET_CLIENTE_TIENE_FE: criterio unico de "cliente con factura electronica emitida".
--     Executable (sin SUSPEND): lo usan el trigger TR_CLIENTES_BU_NIT_FE y PROC_VAL_CLIENTE_TIENE_FE.
--   * PROC_VAL_CLIENTE_TIENE_FE: publico, selectable, contrato RESULTADO/MENSAJE_ERROR.
--     Se expone como webservice homonimo (crear_webservice_desde_procedure).
-- Ejecutar ANTES de 02-tr_clientes_bu_nit_fe.sql (el trigger depende del PRV).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_CLIENTE_TIENE_FE (
    P_COD_CLIENTE INTEGER
)
RETURNS (
    TIENE_FE SMALLINT
)
AS
/*
  Nombre: PRV_GET_CLIENTE_TIENE_FE
  Descripcion: Indica si el cliente tiene al menos una factura electronica emitida
               (fila en COMPROBANTES_FE_GEN_COL para alguno de sus COMPROBANTES).
  Precondiciones: P_COD_CLIENTE no nulo (lo valida el llamador).
  Postcondiciones: TIENE_FE = 1 si tiene FE emitida, 0 si no. No modifica datos.
  Ultima modificacion: 2026-10-13 - ap-ticket-74936-bloqueo-nit-cliente-fe
*/
BEGIN
  TIENE_FE = 0;

  IF (EXISTS (
        SELECT 1
        FROM COMPROBANTES C
        INNER JOIN COMPROBANTES_FE_GEN_COL G
          ON G.COD_TALONARIO = C.COD_TALONARIO
         AND G.NRO_COMPROBANTE = C.NRO_COMPROBANTE
        WHERE C.COD_CLIENTE = :P_COD_CLIENTE)) THEN
    TIENE_FE = 1;
END^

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
