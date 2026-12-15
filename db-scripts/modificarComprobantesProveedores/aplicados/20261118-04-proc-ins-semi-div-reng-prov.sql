-- Change: apt-tarea-6854-dividir-renglon-comp-prov | Task: 1.4 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- Objeto nuevo. Inverso: DROP PROCEDURE PROC_INS_SEMI_DIV_RENG_PROV;
-- (borrar antes su webservice)
-- Requiere: 01-semi-det-div-renglones-prov.sql y 02-prv-val-reng-orig-div-prov.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_SEMI_DIV_RENG_PROV (
    P_COD_COMPROBANTE_PROVEEDOR INTEGER,
    P_ORDEN                     INTEGER)
RETURNS (
    RESULTADO     SMALLINT,
    MENSAJE_ERROR VARCHAR(500))
AS
/*
  Nombre: PROC_INS_SEMI_DIV_RENG_PROV
  Descripción: inicia el staging de la división de un renglón de artículo de un comprobante de
    proveedor (formulario modificarComprobantesProveedores, tarea JKmate 6854). Valida que el
    renglón pueda dividirse (PRV_VAL_RENG_ORIG_DIV_PROV) y vacía su lote en
    SEMI_DET_DIV_RENGLONES_PROV, descartando una carga anterior que no se confirmó.
    Con RESULTADO 0 el formulario no abre el modal de división.
  Última modificación: 2026-11-18
*/
DECLARE VARIABLE V_ERROR VARCHAR(500);
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  IF (P_COD_COMPROBANTE_PROVEEDOR IS NULL OR P_ORDEN IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe indicar el comprobante y el renglón a dividir.';
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 V.MENSAJE_ERROR
  FROM PRV_VAL_RENG_ORIG_DIV_PROV(:P_COD_COMPROBANTE_PROVEEDOR, :P_ORDEN) V
  INTO :V_ERROR;
  IF (V_ERROR IS NOT NULL) THEN
  BEGIN
    MENSAJE_ERROR = V_ERROR;
    SUSPEND;
    EXIT;
  END

  DELETE FROM SEMI_DET_DIV_RENGLONES_PROV S
  WHERE S.COD_COMPROBANTE_PROVEEDOR = :P_COD_COMPROBANTE_PROVEEDOR
    AND S.ORDEN = :P_ORDEN;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^
