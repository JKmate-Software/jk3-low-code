-- Change: dm-ticket-75335-reactivacion-masiva-solicitudes | Task: 9.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
-- Nivelacion de DESARROLLO con Plenitud: PROC_ANULAR_CUOTA_PER no existe en DESARROLLO. Cuerpo copiado textual de
-- plenitud-test (2026-11-13), firma: 3 INTEGER de entrada; RESULTADO INTEGER y MENSAJE_ERROR VARCHAR(100) de salida.
-- Lo invoca PROC_SET_REACTIVACION_MASIVA (13) para anular las cuotas impagas del periodo de baja.
-- Al archivar NO se sube a migraciones si el texto coincide con el de Plenitud (design.md, Migration Plan).
-- Inverso (solo DESARROLLO): DROP PROCEDURE PROC_ANULAR_CUOTA_PER;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_ANULAR_CUOTA_PER (
    COD_CONFIGURACION INTEGER,
    CUOTA INTEGER,
    PAGO INTEGER
)
RETURNS (
    RESULTADO INTEGER,
    MENSAJE_ERROR VARCHAR(100)
)
AS
DECLARE VARIABLE NRO_COMPROBANTE_FACTURACION VARCHAR(15);
  DECLARE VARIABLE NRO_COMPROBANTE_emision VARCHAR(15);
  DECLARE VARIABLE NRO_COMPROBANTE_imputacion VARCHAR(15);
  DECLARE VARIABLE COD_MOVIMIENTO INTEGER;
  DECLARE VARIABLE COD_MOVIMIENTO_ANT INTEGER;
  DECLARE VARIABLE FECHA_REND DATE;
  DECLARE VARIABLE FECHA_PAGO DATE;

BEGIN

  NRO_COMPROBANTE_FACTURACION= NULL;

  SELECT C.NRO_COMPROBANTE_FACTURACION  ,  c.NRO_COMPROBANTE_EMISION,
     c.NRO_COMPROBANTE_IMPUTACION, c.COD_MOVIMIENTO_FONDO,
         c.COD_MOVIMIENTO_TRAS_ANT, COALESCE ( c.FECHA_RENDICION, c.FECHA_PAGO)
  FROM   CUOTAS_PERIODICAS C
  WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION AND
  C.CUOTA=  :CUOTA  AND C.PAGO = :PAGO
  INTO :NRO_COMPROBANTE_FACTURACION, :NRO_COMPROBANTE_EMISION, :NRO_COMPROBANTE_IMPUTACION, :COD_MOVIMIENTO,
  :COD_MOVIMIENTO_ANT, :FECHA_REND;

  IF (COALESCE  (:NRO_COMPROBANTE_FACTURACION ,'') <> '')THEN
  BEGIN
    MENSAJE_ERROR = 'La cuota tiene facturas relacionadas no se puede anular.';
    RESULTADO = -1;
    suspend;
    EXIT;
  END
  IF (COALESCE  (:NRO_COMPROBANTE_EMISION  ,'') <> '')THEN
  BEGIN
    MENSAJE_ERROR = 'La cuota tiene comprobantes de emisión  no se puede anular.';
    RESULTADO = -1;
    suspend;
    EXIT;
  END
  IF (COALESCE  (:NRO_COMPROBANTE_IMPUTACION  ,'') <> '')THEN
  BEGIN
    MENSAJE_ERROR = 'La cuota tiene comprobantes de imputacion no se puede anular.';
    RESULTADO = -1;
    suspend;
    EXIT;
  END
  IF (:COD_MOVIMIENTO_ANT is not null)THEN
  BEGIN
    MENSAJE_ERROR = 'La cuota tiene movimientos traslado de fondos no se puede anular.';
    RESULTADO = -1;
    suspend;
    EXIT;
  END
  IF (:COD_MOVIMIENTO is not null)THEN
  BEGIN
    MENSAJE_ERROR = 'La cuota tiene movimientos de fondos no se puede anular.';
    RESULTADO = -1;
    suspend;
    EXIT;
  END
  IF (:FECHA_REND is not null)THEN
  BEGIN
    MENSAJE_ERROR = 'La cuota esta pagada no se puede anular.';
    RESULTADO = -1;
    suspend;
    EXIT;
  END

  UPDATE CUOTAS_PERIODICAS C
  SET C.ANULADO = 1
  WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION
  AND C.CUOTA = :CUOTA
  AND C.PAGO = :PAGO;

  RESULTADO = ROW_COUNT;
  suspend;


END^

SET TERM ; ^
