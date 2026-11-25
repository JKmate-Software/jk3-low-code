-- Change: apt-tarea-6854-dividir-renglon-comp-prov | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- Objeto nuevo. Inverso: DROP PROCEDURE PROC_SET_SEMI_DIV_RENG_PROV;
-- (borrar antes su webservice)
-- Requiere: 01-semi-det-div-renglones-prov.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_SEMI_DIV_RENG_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN                     INTEGER,
    P_COD_ARTICULO              VARCHAR(50),
    P_TOTAL                     NUMERIC(18,3))
RETURNS (
    RESULTADO     SMALLINT,
    MENSAJE_ERROR VARCHAR(500))
AS
/*
  Nombre: PROC_SET_SEMI_DIV_RENG_PROV
  Descripción: agrega un artículo destino al staging de la división de un renglón de un
    comprobante de proveedor (formulario modificarComprobantesProveedores, tarea JKmate 6854). Si
    el artículo ya estaba en el lote, reemplaza su total. Solo valida el destino (artículo
    existente, total > 0); las reglas de conjunto (cantidad, suma, cuenta contable) las valida
    PRV_CALC_DIV_RENGLON_PROV al calcular y al confirmar.
  Última modificación: 2026-11-18
*/
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  IF (P_COD_COMPROBANTE_PROVEEDOR IS NULL OR P_ORDEN IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar el comprobante y el renglón a dividir.';
    SUSPEND;
    EXIT;
  END
  IF (TRIM(COALESCE(P_COD_ARTICULO, '')) = '') THEN
  BEGIN
    MENSAJE_ERROR = 'Debe seleccionar un artículo.';
    SUSPEND;
    EXIT;
  END
  IF (NOT EXISTS (SELECT 1 FROM ARTICULOS A WHERE A.COD_ARTICULO = :P_COD_ARTICULO)) THEN
  BEGIN
    MENSAJE_ERROR = 'El artículo ' || :P_COD_ARTICULO || ' no existe.';
    SUSPEND;
    EXIT;
  END
  IF (COALESCE(P_TOTAL, 0) <= 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El total del artículo ' || :P_COD_ARTICULO || ' debe ser mayor a 0.';
    SUSPEND;
    EXIT;
  END

  UPDATE OR INSERT INTO SEMI_DET_DIV_RENGLONES_PROV (
    COD_SEMI_DET_DIV_RENGLON_PROV, COD_COMPROBANTE_PROVEEDOR, ORDEN, COD_ARTICULO, TOTAL)
  VALUES (
    COALESCE((SELECT S.COD_SEMI_DET_DIV_RENGLON_PROV
              FROM SEMI_DET_DIV_RENGLONES_PROV S
              WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
                AND S.ORDEN = :P_ORDEN
                AND S.COD_ARTICULO = :P_COD_ARTICULO),
             GEN_ID(GEN_SEMI_DET_DIV_RENGLONES_PROV, 1)),
    :P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN, :P_COD_ARTICULO, :P_TOTAL)
  MATCHING (COD_COMPROBANTE_PROVEEDOR, ORDEN, COD_ARTICULO);

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
