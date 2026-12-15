-- Change: apt-tarea-6854-dividir-renglon-comp-prov | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- Objeto nuevo. Inverso: DROP PROCEDURE PROC_DEL_SEMI_DIV_RENG_PROV;
-- (borrar antes su webservice)
-- Requiere: 01-semi-det-div-renglones-prov.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_DEL_SEMI_DIV_RENG_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN                     INTEGER,
    P_COD_ARTICULO              VARCHAR(50))
RETURNS (
    RESULTADO     SMALLINT,
    MENSAJE_ERROR VARCHAR(500))
AS
/*
  Nombre: PROC_DEL_SEMI_DIV_RENG_PROV
  Descripción: quita un artículo destino del staging de la división de un renglón de un
    comprobante de proveedor (formulario modificarComprobantesProveedores, tarea JKmate 6854).
  Última modificación: 2026-11-18
*/
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  IF (P_COD_COMPROBANTE_PROVEEDOR IS NULL OR P_ORDEN IS NULL
      OR TRIM(COALESCE(P_COD_ARTICULO, '')) = '') THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar el renglón y el artículo a quitar.';
    SUSPEND;
    EXIT;
  END

  DELETE FROM SEMI_DET_DIV_RENGLONES_PROV S
  WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND S.ORDEN = :P_ORDEN
    AND S.COD_ARTICULO = :P_COD_ARTICULO;

  IF (ROW_COUNT = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El artículo ' || :P_COD_ARTICULO || ' no está cargado en la división.';
    SUSPEND;
    EXIT;
  END

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
