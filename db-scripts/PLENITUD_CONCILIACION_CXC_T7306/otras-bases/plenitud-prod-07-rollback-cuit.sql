-- Tarea 7306 | Ticket 75757 | Change: ap-tarea-7306-conciliar-cxc-tanda-1
-- Base: plenitud-prod (nunca DESARROLLO). Con ok del desarrollador; una sentencia por vez, con parametro change.
-- SOLO PARA REVERTIR el script 06: vuelve a dejar el CUIT vacio en los 32 clientes. Todo o nada.
-- No repone el espacio doble del nombre del cliente 7540348.
-- Esperado: CLIENTES_ACT 32.
SET TERM ^ ;
EXECUTE BLOCK
RETURNS (CLIENTES_ACT INTEGER)
AS
BEGIN
  UPDATE CLIENTES C
  SET C.CUIT = ''
  WHERE C.CUIT IS NULL AND COALESCE(TRIM(C.NRO_DOCUMENTO), '') <> ''
    AND C.COD_CLIENTE IN (
      7535824, 7536379, 7537124, 7537413, 7537883, 7537884, 7537885, 7537886,
      7537887, 7537888, 7538022, 7538023, 7538024, 7538505, 7539925, 7540348,
      7540350, 7541587, 7541588, 7541590, 7541812, 7541813, 7542088, 7542163,
      7542427, 7542484, 7543181, 7543183, 7543184, 7543307, 7543312, 7543332);
  CLIENTES_ACT = ROW_COUNT;
  IF (CLIENTES_ACT <> 32) THEN
    EXCEPTION EX_TMP_75757 'Clientes con CUIT en NULL, se esperaban 32: ' || CLIENTES_ACT;

  SUSPEND;
END^
SET TERM ; ^
