-- Tarea 7306 | Ticket 75757 | Change: ap-tarea-7306-conciliar-cxc-tanda-1
-- Base: plenitud-prod (nunca DESARROLLO). Con ok del desarrollador; una sentencia por vez, con parametro change.
-- Pasa a NULL el CUIT vacio de 32 clientes con documento. Cuentas por Cobrar usa COALESCE(CUIT, NRO_DOCUMENTO), y con ''
-- informaba el saldo sin documento. TR_CLIENTES_AU_DOCUMENTO reescribe el documento en los asientos del cliente: ninguno cambia
-- de valor (C5 del script 01). TR_CLIENTES_NOMBRES quita un espacio doble en el nombre del cliente 7540348.
-- Requiere EX_TMP_75757. Rollback: plenitud-prod-07-rollback-cuit.sql.
-- Esperado: CLIENTES_ACT 32.
SET TERM ^ ;
EXECUTE BLOCK
RETURNS (CLIENTES_ACT INTEGER)
AS
BEGIN
  UPDATE CLIENTES C
  SET C.CUIT = NULL
  WHERE C.CUIT = '' AND COALESCE(TRIM(C.NRO_DOCUMENTO), '') <> ''
    AND C.COD_CLIENTE IN (
      7535824, 7536379, 7537124, 7537413, 7537883, 7537884, 7537885, 7537886,
      7537887, 7537888, 7538022, 7538023, 7538024, 7538505, 7539925, 7540348,
      7540350, 7541587, 7541588, 7541590, 7541812, 7541813, 7542088, 7542163,
      7542427, 7542484, 7543181, 7543183, 7543184, 7543307, 7543312, 7543332);
  CLIENTES_ACT = ROW_COUNT;
  IF (CLIENTES_ACT <> 32) THEN
    EXCEPTION EX_TMP_75757 'Clientes con CUIT vacio, se esperaban 32: ' || CLIENTES_ACT;

  SUSPEND;
END^
SET TERM ; ^
