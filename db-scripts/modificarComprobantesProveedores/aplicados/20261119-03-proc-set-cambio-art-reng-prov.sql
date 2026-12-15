-- Change: apt-tarea-6886-cambiar-articulo-renglon-comp-prov | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-19
-- Objeto nuevo. Inverso: DROP PROCEDURE PROC_SET_CAMBIO_ART_RENG_PROV; (antes, borrar su webservice)
-- Requiere: 02-prv-calc-cambio-art-prov.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_CAMBIO_ART_RENG_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN                     INTEGER,
    P_COD_ARTICULO              VARCHAR(50))
RETURNS (
    RESULTADO           SMALLINT,
    MENSAJE_ERROR       VARCHAR(500),
    COD_ARTICULO        VARCHAR(50),
    DETALLE             VARCHAR(100),
    CANTIDAD            NUMERIC(18,3),
    IMPORTE             NUMERIC(18,3),
    TOTAL               NUMERIC(18,3),
    NETO                NUMERIC(18,3),
    IVA                 NUMERIC(18,3),
    IMPUESTO            NUMERIC(18,3),
    NO_GRAVADO          NUMERIC(18,3),
    EXENTO              NUMERIC(18,3),
    PERCEPCION_IVA      NUMERIC(18,3),
    PERCEPCION_IMPUESTO NUMERIC(18,3))
AS
/*
  Nombre: PROC_SET_CAMBIO_ART_RENG_PROV
  Descripción: elige el artículo nuevo para cambiar el artículo de un renglón de un comprobante de
    proveedor (formulario modificarComprobantesProveedores, tarea JKmate 6886). Reemplaza el lote
    del renglón en SEMI_DET_DIV_RENGLONES_PROV por un único destino con el artículo elegido y el
    TOTAL del renglón original, y devuelve la previsualización de PRV_CALC_CAMBIO_ART_PROV.
    Con error de validación devuelve una fila con RESULTADO 0 y MENSAJE_ERROR.
  Última modificación: 2026-11-19
*/
DECLARE VARIABLE V_TOTAL_ORIG NUMERIC(18,3);
DECLARE VARIABLE V_EXISTE     SMALLINT;
BEGIN
  RESULTADO = 0;

  IF (P_COD_COMPROBANTE_PROVEEDOR IS NULL OR P_ORDEN IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar el comprobante y el renglón.';
    SUSPEND;
    EXIT;
  END
  IF (COALESCE(TRIM(P_COD_ARTICULO), '') = '') THEN
  BEGIN
    MENSAJE_ERROR = 'Debe elegir el artículo nuevo.';
    SUSPEND;
    EXIT;
  END

  SELECT MAX(1) FROM ARTICULOS A WHERE A.COD_ARTICULO = :P_COD_ARTICULO INTO :V_EXISTE;
  IF (V_EXISTE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'El artículo ' || :P_COD_ARTICULO || ' no existe.';
    SUSPEND;
    EXIT;
  END

  SELECT D.TOTAL FROM DET_COMPROBANTES_PROVEEDORES D
  WHERE D.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND D.ORDEN = :P_ORDEN
  INTO :V_TOTAL_ORIG;
  IF (V_TOTAL_ORIG IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'El renglón no existe.';
    SUSPEND;
    EXIT;
  END

  /* Un solo destino por lote: elegir otro artículo reemplaza al anterior */
  DELETE FROM SEMI_DET_DIV_RENGLONES_PROV S
  WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND S.ORDEN = :P_ORDEN;

  INSERT INTO SEMI_DET_DIV_RENGLONES_PROV (
    COD_SEMI_DET_DIV_RENGLON_PROV, COD_COMPROBANTE_PROVEEDOR, ORDEN, COD_ARTICULO, TOTAL)
  VALUES (
    GEN_ID(GEN_SEMI_DET_DIV_RENGLONES_PROV, 1), :P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN,
    :P_COD_ARTICULO, :V_TOTAL_ORIG);

  FOR SELECT C.COD_ARTICULO, C.DETALLE, C.CANTIDAD, C.IMPORTE, C.TOTAL, C.NETO, C.IVA, C.IMPUESTO,
             C.NO_GRAVADO, C.EXENTO, C.PERCEPCION_IVA, C.PERCEPCION_IMPUESTO, C.MENSAJE_ERROR
      FROM PRV_CALC_CAMBIO_ART_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN) C
      INTO :COD_ARTICULO, :DETALLE, :CANTIDAD, :IMPORTE, :TOTAL, :NETO, :IVA, :IMPUESTO,
           :NO_GRAVADO, :EXENTO, :PERCEPCION_IVA, :PERCEPCION_IMPUESTO, :MENSAJE_ERROR
  DO
  BEGIN
    IF (MENSAJE_ERROR IS NOT NULL) THEN
      RESULTADO = 0;
    ELSE
      RESULTADO = 1;
    SUSPEND;
  END
END^

SET TERM ; ^
