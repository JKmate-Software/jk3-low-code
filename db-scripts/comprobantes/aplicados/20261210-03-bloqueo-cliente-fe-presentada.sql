-- Change: ap-tarea-7171-auditar-bloquear-cliente-fe | Task: 3.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-10
-- Change: ap-tarea-7171-auditar-bloquear-cliente-fe | Tarea JKmate #7171
-- Bloqueo del cambio de cliente o documento en un comprobante electronico ya presentado a la
-- DIAN (COMPROBANTES_FE_GEN_COL.XML_GENERADO = 1). Solo actua con el precompilador PRJ_PLENITUD.
-- Objetos nuevos: EX_COMP_CLIENTE_FE_PRESENTADA, PRV_GET_COMP_FE_PRESENTADA,
--                 TR_COMPROBANTES_BU_CLI_FE.
-- Inverso:
--   DROP TRIGGER TR_COMPROBANTES_BU_CLI_FE;
--   DROP PROCEDURE PRV_GET_COMP_FE_PRESENTADA;
--   DROP EXCEPTION EX_COMP_CLIENTE_FE_PRESENTADA;

CREATE OR ALTER EXCEPTION EX_COMP_CLIENTE_FE_PRESENTADA 'No se puede cambiar el cliente ni el documento de una factura electrónica ya presentada a la DIAN. Corresponde emitir una nota crédito y una factura nueva.';

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_COMP_FE_PRESENTADA (
    P_COD_TALONARIO   INTEGER,
    P_NRO_COMPROBANTE VARCHAR(15)
)
RETURNS (
    PRESENTADA SMALLINT
)
AS
/*
  Nombre: PRV_GET_COMP_FE_PRESENTADA
  Descripcion: Indica si el comprobante es una factura electrónica ya presentada a la DIAN:
               fila en COMPROBANTES_FE_GEN_COL con XML_GENERADO = 1.
  Precondiciones: P_COD_TALONARIO y P_NRO_COMPROBANTE no nulos (lo garantiza el llamador).
  Postcondiciones: PRESENTADA = 1 si está presentada, 0 si no. No modifica datos.
  Ultima modificacion: 2026-12-10 - ap-tarea-7171-auditar-bloquear-cliente-fe
*/
BEGIN
  PRESENTADA = 0;

  IF (EXISTS (
        SELECT 1
        FROM COMPROBANTES_FE_GEN_COL G
        WHERE G.COD_TALONARIO = :P_COD_TALONARIO
          AND G.NRO_COMPROBANTE = :P_NRO_COMPROBANTE
          AND G.XML_GENERADO = 1)) THEN
    PRESENTADA = 1;
END^

CREATE OR ALTER TRIGGER TR_COMPROBANTES_BU_CLI_FE FOR COMPROBANTES
ACTIVE BEFORE UPDATE POSITION 10
AS
/*
  Nombre: TR_COMPROBANTES_BU_CLI_FE
  Descripcion: Con PRJ_PLENITUD, rechaza en una FE presentada a la DIAN el cambio de
               NRO_DOCUMENTO o CUIT del comprobante, y el cambio de COD_CLIENTE hacia un
               cliente con otro NIT (COALESCE(NRO_DOCUMENTO, CUIT) de CLIENTES, igual que
               PROC_GET_ADQ_FE_COLOMBIA). Con el mismo NIT (unión de clientes repetidos) deja
               pasar. Orden de costo: comparación en memoria, precompilador, FE presentada,
               NIT de los clientes.
  Ultima modificacion: 2026-12-10 - ap-tarea-7171-auditar-bloquear-cliente-fe
*/
DECLARE VARIABLE V_CAMBIO_CLIENTE SMALLINT;
DECLARE VARIABLE V_CAMBIO_DOCUMENTO SMALLINT;
DECLARE VARIABLE V_EXISTE INTEGER;
DECLARE VARIABLE V_PRESENTADA SMALLINT;
DECLARE VARIABLE V_NIT_ANTERIOR VARCHAR(30);
DECLARE VARIABLE V_NIT_NUEVO VARCHAR(30);
BEGIN
  V_CAMBIO_CLIENTE = 0;
  V_CAMBIO_DOCUMENTO = 0;

  IF (OLD.COD_CLIENTE IS DISTINCT FROM NEW.COD_CLIENTE) THEN
    V_CAMBIO_CLIENTE = 1;

  IF ((NULLIF(TRIM(OLD.NRO_DOCUMENTO), '') IS DISTINCT FROM NULLIF(TRIM(NEW.NRO_DOCUMENTO), ''))
      OR (NULLIF(TRIM(OLD.CUIT), '') IS DISTINCT FROM NULLIF(TRIM(NEW.CUIT), ''))) THEN
    V_CAMBIO_DOCUMENTO = 1;

  IF (V_CAMBIO_CLIENTE = 0 AND V_CAMBIO_DOCUMENTO = 0) THEN
    EXIT;

  V_EXISTE = 0;
  SELECT EXISTE FROM PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD') INTO :V_EXISTE;
  IF (COALESCE(V_EXISTE, 0) <> 1) THEN
    EXIT;

  EXECUTE PROCEDURE PRV_GET_COMP_FE_PRESENTADA (OLD.COD_TALONARIO, OLD.NRO_COMPROBANTE)
    RETURNING_VALUES :V_PRESENTADA;
  IF (COALESCE(V_PRESENTADA, 0) <> 1) THEN
    EXIT;

  IF (V_CAMBIO_DOCUMENTO = 1) THEN
    EXCEPTION EX_COMP_CLIENTE_FE_PRESENTADA
      'No se puede cambiar el documento del cliente del comprobante ' || OLD.NRO_COMPROBANTE ||
      ': es una factura electrónica ya presentada a la DIAN. Corresponde emitir una nota crédito y una factura nueva.';

  V_NIT_ANTERIOR = NULL;
  V_NIT_NUEVO = NULL;

  SELECT NULLIF(TRIM(COALESCE(CL.NRO_DOCUMENTO, CL.CUIT)), '')
  FROM CLIENTES CL
  WHERE CL.COD_CLIENTE = OLD.COD_CLIENTE
  INTO :V_NIT_ANTERIOR;

  SELECT NULLIF(TRIM(COALESCE(CL.NRO_DOCUMENTO, CL.CUIT)), '')
  FROM CLIENTES CL
  WHERE CL.COD_CLIENTE = NEW.COD_CLIENTE
  INTO :V_NIT_NUEVO;

  IF (V_NIT_ANTERIOR IS NULL OR V_NIT_NUEVO IS NULL OR V_NIT_ANTERIOR <> V_NIT_NUEVO) THEN
    EXCEPTION EX_COMP_CLIENTE_FE_PRESENTADA
      'No se puede cambiar el cliente del comprobante ' || OLD.NRO_COMPROBANTE ||
      ' a un cliente con otro NIT: es una factura electrónica ya presentada a la DIAN. Corresponde emitir una nota crédito y una factura nueva.';
END^

SET TERM ; ^
