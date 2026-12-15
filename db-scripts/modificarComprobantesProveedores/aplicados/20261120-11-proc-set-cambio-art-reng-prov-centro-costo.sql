-- Change: apt-tarea-6892-centro-costo-div-cambio-art-comp-prov | Task: 2.11 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Modifica PROC_SET_CAMBIO_ART_RENG_PROV: agrega al final P_COD_CENTRO_COSTO (DEFAULT NULL, así el
-- SSQL actual del webservice sigue funcionando hasta que se actualice) y las salidas
-- COD_CENTRO_COSTO y CENTRO_COSTO. Valida que el centro de costo exista; si el comprobante está
-- contabilizado graba NULL (= el del original). Ver design.md Decisiones 2 y 6.
-- Requiere: 01, 02 y 05. Respaldo: rollback/11-proc-set-cambio-art-reng-prov-centro-costo-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_CAMBIO_ART_RENG_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN                     INTEGER,
    P_COD_ARTICULO              VARCHAR(50),
    P_COD_CENTRO_COSTO          INTEGER DEFAULT NULL)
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
    PERCEPCION_IMPUESTO NUMERIC(18,3),
    COD_CENTRO_COSTO    INTEGER,
    CENTRO_COSTO        VARCHAR(50))
AS
/*
  Nombre: PROC_SET_CAMBIO_ART_RENG_PROV
  Descripción: elige el artículo nuevo y el centro de costo para cambiar el artículo de un renglón
    de un comprobante de proveedor (formulario modificarComprobantesProveedores, tarea JKmate
    6886). Reemplaza el lote del renglón en SEMI_DET_DIV_RENGLONES_PROV por un único destino con el
    artículo elegido, el TOTAL del renglón original y el centro de costo (NULL = el del original;
    si el comprobante está contabilizado se ignora, tarea 6892), y devuelve la previsualización de
    PRV_CALC_CAMBIO_ART_PROV.
    Con error de validación devuelve una fila con RESULTADO 0 y MENSAJE_ERROR.
  Última modificación: 2026-11-20 - P_COD_CENTRO_COSTO y centro de costo en la salida (tarea 6892)
*/
DECLARE VARIABLE V_TOTAL_ORIG NUMERIC(18,3);
DECLARE VARIABLE V_EXISTE     SMALLINT;
DECLARE VARIABLE V_ES_CONTAB  SMALLINT;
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

  IF (P_COD_CENTRO_COSTO IS NOT NULL AND
      NOT EXISTS (SELECT 1 FROM CENTROS_COSTOS CC WHERE CC.COD_CENTRO_COSTO = :P_COD_CENTRO_COSTO)) THEN
  BEGIN
    MENSAJE_ERROR = 'El centro de costo ' || :P_COD_CENTRO_COSTO || ' no existe.';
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

  /* Comprobante contabilizado: el centro de costo queda el del original */
  SELECT FIRST 1 G.ES_CONTABILIZADO
  FROM PRV_GET_CONTAB_COMP_PROV(:P_COD_COMPROBANTE_PROVEEDOR) G
  INTO :V_ES_CONTAB;
  IF (V_ES_CONTAB = 1) THEN
    P_COD_CENTRO_COSTO = NULL;

  /* Un solo destino por lote: elegir otro artículo reemplaza al anterior */
  DELETE FROM SEMI_DET_DIV_RENGLONES_PROV S
  WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND S.ORDEN = :P_ORDEN;

  INSERT INTO SEMI_DET_DIV_RENGLONES_PROV (
    COD_SEMI_DET_DIV_RENGLON_PROV, COD_COMPROBANTE_PROVEEDOR, ORDEN, COD_ARTICULO, TOTAL,
    COD_CENTRO_COSTO)
  VALUES (
    GEN_ID(GEN_SEMI_DET_DIV_RENGLONES_PROV, 1), :P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN,
    :P_COD_ARTICULO, :V_TOTAL_ORIG, :P_COD_CENTRO_COSTO);

  FOR SELECT C.COD_ARTICULO, C.DETALLE, C.CANTIDAD, C.IMPORTE, C.TOTAL, C.NETO, C.IVA, C.IMPUESTO,
             C.NO_GRAVADO, C.EXENTO, C.PERCEPCION_IVA, C.PERCEPCION_IMPUESTO, C.MENSAJE_ERROR,
             C.COD_CENTRO_COSTO, C.CENTRO_COSTO
      FROM PRV_CALC_CAMBIO_ART_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN) C
      INTO :COD_ARTICULO, :DETALLE, :CANTIDAD, :IMPORTE, :TOTAL, :NETO, :IVA, :IMPUESTO,
           :NO_GRAVADO, :EXENTO, :PERCEPCION_IVA, :PERCEPCION_IMPUESTO, :MENSAJE_ERROR,
           :COD_CENTRO_COSTO, :CENTRO_COSTO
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
