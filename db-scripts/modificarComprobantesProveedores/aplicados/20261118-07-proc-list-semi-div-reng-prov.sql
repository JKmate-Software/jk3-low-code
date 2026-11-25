-- Change: apt-tarea-6854-dividir-renglon-comp-prov | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- Objeto nuevo. Inverso: DROP PROCEDURE PROC_LIST_SEMI_DIV_RENG_PROV;
-- (borrar antes su webservice)
-- Requiere: 01-semi-det-div-renglones-prov.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_SEMI_DIV_RENG_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN                     INTEGER)
RETURNS (
    COD_ARTICULO VARCHAR(50),
    DETALLE      VARCHAR(100),
    TOTAL        NUMERIC(18,3))
AS
/*
  Nombre: PROC_LIST_SEMI_DIV_RENG_PROV
  Descripción: lista los artículos destino cargados en el staging de la división de un renglón de
    un comprobante de proveedor, en orden de alta (formulario modificarComprobantesProveedores,
    GRILLA_DIVISION, tarea JKmate 6854). Solo lectura.
  Última modificación: 2026-11-18
*/
BEGIN
  FOR SELECT S.COD_ARTICULO, A.DESCRIPCION, S.TOTAL
      FROM SEMI_DET_DIV_RENGLONES_PROV S
      INNER JOIN ARTICULOS A ON A.COD_ARTICULO = S.COD_ARTICULO
      WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
        AND S.ORDEN = :P_ORDEN
      ORDER BY S.COD_SEMI_DET_DIV_RENGLON_PROV
      INTO :COD_ARTICULO, :DETALLE, :TOTAL
  DO
    SUSPEND;
END^

SET TERM ; ^
