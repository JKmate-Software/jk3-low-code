-- Change: (sin change, pedido directo) | Task: - | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-15
-- Modifica un objeto existente: respaldo en rollback/20261215-proc_get_prox_nro_comprob_real2-nota-solo-consulta-rollback.sql
-- Unico cambio: nota de uso en el SP. En DESARROLLO la logica ya era de solo consulta (MAX + 1). Misma firma.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_PROX_NRO_COMPROB_REAL2 (
    COD_TALONARIO_ENTRA INTEGER
)
RETURNS (
    LETRA VARCHAR(1),
    PUNTO_VENTA VARCHAR(4),
    NRO_COMPROBANTE VARCHAR(15),
    NRO INTEGER
)
AS
DECLARE VARIABLE NRO_INICAL INTEGER;
/*
  IMPORTANTE: SP DE SOLO CONSULTA. NO USAR GENERADORES NI MODIFICAR DATOS.
  Muchos formularios (por ejemplo, Movimientos de Fondos) llaman a este SP solo para VER el proximo
  numero del talonario. Por eso no debe usar GEN_ID / NEXT VALUE FOR / SET GENERATOR, aunque el
  talonario tenga NUMERACION_AUTOMATICA = 1 y GENERADOR, ni hacer INSERT, UPDATE o DELETE.
  Si consume el generador, cada consulta pierde un numero y la numeracion queda con saltos
  (paso en Plenitud produccion desde el 10/12/2026).
  Para tomar el numero definitivo al grabar, usar PROC_GET_PROX_NRO_COMPROB_GEN.
*/
BEGIN
  SELECT T.LETRA, LPAD(T.PUNTO_VENTA,4,'0'), T.NUMERO_INICIO
  FROM TALONARIOS T
  WHERE T.COD_TALONARIO =:COD_TALONARIO_ENTRA
  INTO :LETRA, :PUNTO_VENTA, :NRO_INICAL;

  IF (:LETRA IS NULL) THEN
  BEGIN
    NRO_COMPROBANTE = 'A-0000-00000000';
  END
  ELSE IF (:PUNTO_VENTA IS NULL) THEN
  BEGIN
    NRO_COMPROBANTE = 'A-0000-00000000';
  END
  ELSE
  BEGIN
    NRO = NULL;
    SELECT MAX(CAST(SUBSTRING(COALESCE (C.NRO_COMPROBANTE,'A-0001-00000000') FROM 8 FOR 8) AS INTEGER)) + 1
    FROM COMPROBANTES C
    WHERE c.COD_TALONARIO =:COD_TALONARIO_ENTRA
    INTO :NRO;

    IF (:NRO IS NULL) THEN
    BEGIN
      SELECT MAX(CAST(SUBSTRING(COALESCE (C.NRO_COMPROBANTE,'A-0001-00000000') FROM 9 FOR 9) AS INTEGER)) + 1
      FROM PROC_GET_PROX_NRO_COMP_PRV_REAL(:COD_TALONARIO_ENTRA) C
      INTO :NRO;

      IF (:NRO IS NULL) THEN
      BEGIN
        NRO = COALESCE(:NRO_INICAL, 1);
      END
    END
    NRO_COMPROBANTE= :LETRA || '-'|| :PUNTO_VENTA || '-'  || LPAD(:NRO,8,'0');
  END
  SUSPEND;
END^

SET TERM ; ^
