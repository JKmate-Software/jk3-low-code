-- Change: apt-tarea-6892-centro-costo-div-cambio-art-comp-prov | Task: 2.8 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-20
-- Modifica PROC_LIST_SEMI_DIV_RENG_PROV: agrega al final COD_CENTRO_COSTO y CENTRO_COSTO (centro de
-- costo efectivo de cada destino, misma regla que PRV_CALC_DIV_RENGLON_PROV) para la columna
-- CENTRO_COSTO de GRILLA_DIVISION. Ver design.md Decisión 2.
-- Requiere: 01 y 02. Respaldo: rollback/08-proc-list-semi-div-reng-prov-centro-costo-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_SEMI_DIV_RENG_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN                     INTEGER)
RETURNS (
    COD_ARTICULO     VARCHAR(50),
    DETALLE          VARCHAR(100),
    TOTAL            NUMERIC(18,3),
    COD_CENTRO_COSTO INTEGER,
    CENTRO_COSTO     VARCHAR(50))
AS
/*
  Nombre: PROC_LIST_SEMI_DIV_RENG_PROV
  Descripción: lista los artículos destino cargados en el staging de la división de un renglón de
    un comprobante de proveedor, en orden de alta (formulario modificarComprobantesProveedores,
    GRILLA_DIVISION, tarea JKmate 6854). Devuelve el centro de costo efectivo de cada destino: el
    del renglón original si el comprobante está contabilizado; si no, el elegido o, sin elegir, el
    del original (tarea 6892). Solo lectura.
  Última modificación: 2026-11-20 - centro de costo efectivo (tarea 6892)
*/
DECLARE VARIABLE V_ES_CONTAB SMALLINT;
DECLARE VARIABLE V_CC_ORIG   INTEGER;
DECLARE VARIABLE V_CC_DEST   INTEGER;
BEGIN
  SELECT FIRST 1 G.ES_CONTABILIZADO
  FROM PRV_GET_CONTAB_COMP_PROV(:P_COD_COMPROBANTE_PROVEEDOR) G
  INTO :V_ES_CONTAB;

  SELECT D.COD_CENTRO_COSTO FROM DET_COMPROBANTES_PROVEEDORES D
  WHERE D.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND D.ORDEN = :P_ORDEN
  INTO :V_CC_ORIG;

  FOR SELECT S.COD_ARTICULO, A.DESCRIPCION, S.TOTAL, S.COD_CENTRO_COSTO
      FROM SEMI_DET_DIV_RENGLONES_PROV S
      INNER JOIN ARTICULOS A ON A.COD_ARTICULO = S.COD_ARTICULO
      WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
        AND S.ORDEN = :P_ORDEN
      ORDER BY S.COD_SEMI_DET_DIV_RENGLON_PROV
      INTO :COD_ARTICULO, :DETALLE, :TOTAL, :V_CC_DEST
  DO
  BEGIN
    IF (V_ES_CONTAB = 1) THEN
      COD_CENTRO_COSTO = V_CC_ORIG;
    ELSE
      COD_CENTRO_COSTO = COALESCE(V_CC_DEST, V_CC_ORIG);
    CENTRO_COSTO = NULL;
    SELECT CC.DESCRIPCION FROM CENTROS_COSTOS CC
    WHERE CC.COD_CENTRO_COSTO = :COD_CENTRO_COSTO
    INTO :CENTRO_COSTO;
    SUSPEND;
  END
END^

SET TERM ; ^
