-- Change: ap-ticket-74936-bloqueo-nit-cliente-fe | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-27
-- Change: ap-ticket-74936-bloqueo-nit-cliente-fe (Tarea JKmate #6326, Ticket #74936)
-- Objetos nuevos (no modifica nada existente):
--   * EX_CLIENTE_NIT_CON_FE: excepcion con el mensaje que ve el usuario.
--   * TR_CLIENTES_BU_NIT_FE: BEFORE UPDATE sobre CLIENTES. Si cambia NRO_DOCUMENTO o CUIT
--     (ignorando espacios y tratando '' como NULL), el precompilador PRJ_PLENITUD esta activo y
--     el cliente tiene FE emitida, rechaza el UPDATE. Sin PRJ_PLENITUD no bloquea nunca.
--     Corre antes que cualquier AFTER UPDATE (p. ej. TR_CLIENTES_AU_DOCUMENTO en Plenitud).
-- Requiere 01-prv_get_cliente_tiene_fe.sql aplicado antes.
-- Rollback: DROP TRIGGER TR_CLIENTES_BU_NIT_FE; DROP EXCEPTION EX_CLIENTE_NIT_CON_FE;

CREATE OR ALTER EXCEPTION EX_CLIENTE_NIT_CON_FE
  'No se puede modificar el NIT del cliente porque tiene facturas electronicas emitidas.';

SET TERM ^ ;

CREATE OR ALTER TRIGGER TR_CLIENTES_BU_NIT_FE FOR CLIENTES
ACTIVE BEFORE UPDATE POSITION 10
AS
/*
  Nombre: TR_CLIENTES_BU_NIT_FE
  Descripcion: Con el precompilador PRJ_PLENITUD activo, bloquea el cambio de NIT
               (NRO_DOCUMENTO o CUIT) de un cliente con factura electronica emitida, para que
               no deje de coincidir con lo informado a la DIAN.
  Ultima modificacion: 2026-10-27 - ap-ticket-74936-bloqueo-nit-cliente-fe (solo PRJ_PLENITUD)
*/
DECLARE VARIABLE V_TIENE_FE SMALLINT;
DECLARE VARIABLE V_PRJ_PLENITUD SMALLINT;
BEGIN
  IF (NULLIF(TRIM(OLD.NRO_DOCUMENTO), '') IS DISTINCT FROM NULLIF(TRIM(NEW.NRO_DOCUMENTO), '')
      OR NULLIF(TRIM(OLD.CUIT), '') IS DISTINCT FROM NULLIF(TRIM(NEW.CUIT), '')) THEN
  BEGIN
    SELECT EXISTE FROM PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD')
    INTO :V_PRJ_PLENITUD;

    IF (V_PRJ_PLENITUD = 1) THEN
    BEGIN
      EXECUTE PROCEDURE PRV_GET_CLIENTE_TIENE_FE (OLD.COD_CLIENTE)
        RETURNING_VALUES :V_TIENE_FE;

      IF (V_TIENE_FE = 1) THEN
        EXCEPTION EX_CLIENTE_NIT_CON_FE;
    END
  END
END^

SET TERM ; ^
