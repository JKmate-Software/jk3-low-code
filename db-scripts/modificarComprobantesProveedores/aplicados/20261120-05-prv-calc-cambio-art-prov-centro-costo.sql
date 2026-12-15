-- Change: apt-tarea-6892-centro-costo-div-cambio-art-comp-prov | Task: 2.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Modifica PRV_CALC_CAMBIO_ART_PROV: devuelve al final COD_CENTRO_COSTO y CENTRO_COSTO, el centro
-- de costo efectivo que resuelve PRV_CALC_DIV_RENGLON_PROV. Ver design.md Decisión 2.
-- Requiere: 04. Respaldo: rollback/05-prv-calc-cambio-art-prov-centro-costo-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_CALC_CAMBIO_ART_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN                     INTEGER)
RETURNS (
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
    MENSAJE_ERROR       VARCHAR(500),
    COD_CENTRO_COSTO    INTEGER,
    CENTRO_COSTO        VARCHAR(50))
AS
/*
  Nombre: PRV_CALC_CAMBIO_ART_PROV
  Descripción: valida y calcula el cambio de artículo de un renglón de un comprobante de proveedor
    (tarea JKmate 6886) con el único destino cargado en SEMI_DET_DIV_RENGLONES_PROV. Reusa el
    cálculo de la división (PRV_CALC_DIV_RENGLON_PROV con P_MIN_DESTINOS = 1) y agrega la cantidad
    del original y el precio unitario. No escribe nada.
  Precondiciones: el lote del renglón tiene el destino cargado por PROC_SET_CAMBIO_ART_RENG_PROV.
  Postcondiciones: con error, una sola fila con MENSAJE_ERROR y el resto en NULL. Si no, una fila
    con MENSAJE_ERROR NULL, TOTAL igual al del original, CANTIDAD la del original,
    IMPORTE = ROUND((NETO + NO_GRAVADO + EXENTO) / CANTIDAD, 3) y el centro de costo efectivo
    (COD_CENTRO_COSTO / CENTRO_COSTO) que devuelve PRV_CALC_DIV_RENGLON_PROV.
  Nota: no usa una excepción EX_ porque Firebird 3 no permite leer el texto de una excepción
    atrapada, y los públicos necesitan devolverlo en MENSAJE_ERROR (mismo criterio que la 6854).
  Última modificación: 2026-11-20 - centro de costo efectivo (tarea 6892)
*/
DECLARE VARIABLE V_CANT_DEST   INTEGER;
DECLARE VARIABLE V_ART_ORIG    VARCHAR(50);
DECLARE VARIABLE V_ART_DEST    VARCHAR(50);
DECLARE VARIABLE V_BASE        NUMERIC(18,3);
BEGIN
  MENSAJE_ERROR = NULL;

  SELECT COUNT(*), MAX(S.COD_ARTICULO)
  FROM SEMI_DET_DIV_RENGLONES_PROV S
  WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND S.ORDEN = :P_ORDEN
  INTO :V_CANT_DEST, :V_ART_DEST;

  IF (V_CANT_DEST <> 1) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe elegir el artículo nuevo.';
    SUSPEND;
    EXIT;
  END

  SELECT D.COD_ARTICULO, D.CANTIDAD
  FROM DET_COMPROBANTES_PROVEEDORES D
  WHERE D.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND D.ORDEN = :P_ORDEN
  INTO :V_ART_ORIG, :CANTIDAD;

  IF (V_ART_DEST = V_ART_ORIG) THEN
  BEGIN
    CANTIDAD = NULL;
    MENSAJE_ERROR = 'El artículo nuevo debe ser distinto del artículo actual del renglón.';
    SUSPEND;
    EXIT;
  END

  /* Validaciones del renglón y del destino, cálculo de impuestos y centro de costo efectivo: los
     de la división */
  FOR SELECT C.COD_ARTICULO, C.DETALLE, C.TOTAL, C.NETO, C.IVA, C.IMPUESTO, C.NO_GRAVADO,
             C.EXENTO, C.PERCEPCION_IVA, C.PERCEPCION_IMPUESTO, C.MENSAJE_ERROR,
             C.COD_CENTRO_COSTO, C.CENTRO_COSTO
      FROM PRV_CALC_DIV_RENGLON_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN, 1) C
      INTO :COD_ARTICULO, :DETALLE, :TOTAL, :NETO, :IVA, :IMPUESTO, :NO_GRAVADO,
           :EXENTO, :PERCEPCION_IVA, :PERCEPCION_IMPUESTO, :MENSAJE_ERROR,
           :COD_CENTRO_COSTO, :CENTRO_COSTO
  DO
  BEGIN
    IF (MENSAJE_ERROR IS NOT NULL) THEN
    BEGIN
      CANTIDAD = NULL;
      SUSPEND;
      EXIT;
    END

    IF (COALESCE(CANTIDAD, 0) <= 0) THEN
    BEGIN
      COD_ARTICULO = NULL; DETALLE = NULL; TOTAL = NULL; NETO = NULL; IVA = NULL; IMPUESTO = NULL;
      NO_GRAVADO = NULL; EXENTO = NULL; PERCEPCION_IVA = NULL; PERCEPCION_IMPUESTO = NULL;
      CANTIDAD = NULL; COD_CENTRO_COSTO = NULL; CENTRO_COSTO = NULL;
      MENSAJE_ERROR = 'El renglón no tiene una cantidad válida. No se puede cambiar el artículo.';
      SUSPEND;
      EXIT;
    END

    /* TOTAL es COMPUTED BY de los montos y no usa IMPORTE: el redondeo del unitario no lo altera */
    V_BASE = NETO + NO_GRAVADO + EXENTO;
    IMPORTE = ROUND(V_BASE / CANTIDAD, 3);
    SUSPEND;
  END
END^

SET TERM ; ^
